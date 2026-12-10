#!/usr/bin/env python3
"""fault-proxy.py <listen port> <backend port> <rules file> <log file>: the emulator's way to the backend for the whole
run (launch.sh points the API port at it with adb reverse). It forwards HTTP requests to the backend on localhost and
logs each as "<METHOD> <path> -> <status>". The rules file holds lines "<METHOD> <path prefix> <status>", answered in
order: each rule answers the first request with its method and path prefix after the previous rule fired, with its
status and an empty body, once; a status "+<seconds>" instead forwards that request after the delay. A replaced rules
file starts its rules over. bin/fault.sh writes the rules: a 401 on
GET /api/settings/personal drives the app's refresh and single retry without waiting for a real expiry, and a 500
drives the error a backend failure shows. It stays in the path, so the app's open connections never bypass new rules."""
import http.client
import os
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

listen_port, backend_port, rules_path, log_path = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3], sys.argv[4]
lock = threading.Lock()
state = {'version': None, 'rules': [], 'next': 0}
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


class Proxy(BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'

    def handle_any(self):
        body = self.rfile.read(int(self.headers.get('Content-Length') or 0))
        status = take_rule(self.command, self.path)
        delayed = status is not None and status.startswith('+')
        if delayed:
            time.sleep(float(status[1:]))
        elif status is not None:
            self.send_response(int(status))
            self.send_header('Content-Length', '0')
            self.end_headers()
            log(f'{self.command} {self.path} -> {status} (answered by the proxy)')
            return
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

    do_GET = do_POST = do_PUT = do_DELETE = handle_any

    def log_message(self, *args):
        pass


ThreadingHTTPServer(('127.0.0.1', listen_port), Proxy).serve_forever()
