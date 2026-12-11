#!/usr/bin/env python3
"""fault-proxy.py <listen port> <backend port> <rules file> <log file>: the emulator's way to the backend for the whole
run (launch.sh points the API port at it with adb reverse). It forwards HTTP requests to the backend on localhost and
logs each as "<METHOD> <path> -> <status>". The rules file holds lines "<METHOD> <path prefix> <status>", answered in
order: each rule answers the first request with its method and path prefix after the previous rule fired, with its
status and an empty body, once; a status "+<seconds>" instead forwards that request after the delay. A replaced rules
file starts its rules over. bin/fault.sh writes the rules: a 401 on
GET /api/settings/personal drives the app's refresh and single retry without waiting for a real expiry, and a 500
drives the error a backend failure shows. It stays in the path, so the app's open connections never bypass new rules.
A WebSocket upgrade (the chat) is tunnelled to the backend as raw bytes after the same rule check, so a rule can refuse a
handshake, and the status "stomp-error" makes the proxy accept the handshake itself and answer the STOMP CONNECT with an
ERROR frame and a close, as the backend does for a bearer token it refuses. POST /__proxy/cut from the host closes every
open tunnel, as a lost connection would. POST /__proxy/mute keeps the open tunnels open but drops what the app sends on them,
as a dead connection the app has not noticed yet does, and POST /__proxy/deafen drops what the backend sends on them;
tunnels opened later are not affected. GET /__proxy/social/<provider> is the app's stand-in for that provider's sign-in SDK:
it answers what the file social-<provider> next to the rules file holds ("<status>" and a JSON body on the next line),
which bin/social.sh writes, and 500 without one."""
import base64
import hashlib
import http.client
import os
import socket
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

listen_port, backend_port, rules_path, log_path = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3], sys.argv[4]
lock = threading.Lock()
state = {'version': None, 'rules': [], 'next': 0}
tunnels = set()
muted = set()
deaf = set()
HOP = {'connection', 'keep-alive', 'transfer-encoding', 'te', 'trailer', 'upgrade', 'proxy-authorization', 'proxy-authenticate', 'host', 'content-length'}


def log(line):
    with lock, open(log_path, 'a') as file:
        file.write(line + '\n')


def take_rule(method, path):
    with lock:
        try:
            stat = os.stat(rules_path)
            version = (stat.st_ino, stat.st_mtime_ns, stat.st_size)
        except FileNotFoundError:
            version = None
        if version != state['version']:
            rules = []
            if version is not None:
                with open(rules_path) as file:
                    rules = [line.split() for line in file if line.strip()]
            state.update(version=version, rules=rules, next=0)
        if state['next'] >= len(state['rules']):
            return None
        rule_method, prefix, status = state['rules'][state['next']]
        if method != rule_method or not path.startswith(prefix):
            return None
        state['next'] += 1
        return status


def close(pair):
    for sock in pair:
        try:
            sock.shutdown(socket.SHUT_RDWR)
        except OSError:
            pass


class Proxy(BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'

    def handle_any(self):
        if self.command == 'POST' and self.path == '/__proxy/cut':
            return self.cut()
        if self.command == 'POST' and self.path == '/__proxy/mute':
            return self.drop(muted, 'muted what the app sends')
        if self.command == 'POST' and self.path == '/__proxy/deafen':
            return self.drop(deaf, 'dropped what the backend sends')
        if self.command == 'GET' and self.path.startswith('/__proxy/social/'):
            return self.sign_in(self.path.rsplit('/', 1)[1])
        body = self.rfile.read(int(self.headers.get('Content-Length') or 0))
        status = take_rule(self.command, self.path)
        if status == 'stomp-error':
            return self.refuse_stomp()
        delayed = status is not None and status.startswith('+')
        if delayed:
            time.sleep(float(status[1:]))
        elif status is not None:
            self.send_response(int(status))
            self.send_header('Content-Length', '0')
            self.end_headers()
            log(f'{self.command} {self.path} -> {status} (answered by the proxy)')
            return
        if self.headers.get('Upgrade', '').lower() == 'websocket':
            return self.tunnel()
        connection = http.client.HTTPConnection('127.0.0.1', backend_port, timeout=60)
        headers = {key: value for key, value in self.headers.items() if key.lower() not in HOP}
        connection.request(self.command, self.path, body=body or None, headers=headers)
        response = connection.getresponse()
        data = response.read()
        self.send_response(response.status)
        for key, value in response.getheaders():
            if key.lower() not in HOP:
                self.send_header(key, value)
        self.send_header('Content-Length', str(len(data)))
        self.end_headers()
        self.wfile.write(data)
        log(f'{self.command} {self.path} -> {response.status}' + (f' (delayed {status[1:]} s by the proxy)' if delayed else ''))

    def sign_in(self, provider):
        try:
            with open(os.path.join(os.path.dirname(rules_path), f'social-{provider}')) as file:
                status, _, body = file.read().partition('\n')
        except FileNotFoundError:
            status, body = '500', ''
        data = body.strip().encode()
        self.send_response(int(status))
        self.send_header('Content-Type', 'application/json')
        self.send_header('Content-Length', str(len(data)))
        self.end_headers()
        self.wfile.write(data)
        log(f'{self.command} {self.path} -> {status} (the {provider} SDK stub)')

    def tunnel(self):
        upstream = socket.create_connection(('127.0.0.1', backend_port))
        head = [f'{self.command} {self.path} {self.request_version}'] + [f'{key}: {value}' for key, value in self.headers.items()]
        upstream.sendall(('\r\n'.join(head) + '\r\n\r\n').encode())
        pair = (self.connection, upstream)
        with lock:
            tunnels.add(pair)
        log(f'{self.command} {self.path} -> websocket opened')

        def backend_to_app():
            try:
                while data := upstream.recv(65536):
                    if pair not in deaf:
                        self.connection.sendall(data)
            except OSError:
                pass
            close(pair)

        threading.Thread(target=backend_to_app, daemon=True).start()
        try:
            while data := self.rfile.read1(65536):
                if pair not in muted:
                    upstream.sendall(data)
        except (OSError, ValueError):
            pass
        close(pair)
        with lock:
            tunnels.discard(pair)
            muted.discard(pair)
            deaf.discard(pair)
        self.close_connection = True
        log(f'{self.command} {self.path} -> websocket closed')

    def refuse_stomp(self):
        key = self.headers.get('Sec-WebSocket-Key', '')
        accept = base64.b64encode(hashlib.sha1((key + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').encode()).digest()).decode()
        self.send_response(101)
        self.send_header('Upgrade', 'websocket')
        self.send_header('Connection', 'Upgrade')
        self.send_header('Sec-WebSocket-Accept', accept)
        self.end_headers()
        self.rfile.read1(65536)
        error = b'ERROR\nmessage:Invalid chat bearer token\ncontent-length:0\n\n\x00'
        self.connection.sendall(bytes([0x82, len(error)]) + error + bytes([0x88, 0x00]))
        self.close_connection = True
        log(f'{self.command} {self.path} -> STOMP ERROR (answered by the proxy)')

    def cut(self):
        with lock:
            pairs = list(tunnels)
        for pair in pairs:
            close(pair)
        self.answer_host()
        log(f'cut {len(pairs)} websocket(s)')

    def drop(self, dropping, line):
        with lock:
            dropping.update(tunnels)
        self.answer_host()
        log(line)

    def answer_host(self):
        self.send_response(200)
        self.send_header('Content-Length', '0')
        self.end_headers()

    do_GET = do_POST = do_PUT = do_DELETE = handle_any

    def log_message(self, *args):
        pass


ThreadingHTTPServer(('127.0.0.1', listen_port), Proxy).serve_forever()
