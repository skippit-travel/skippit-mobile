#!/usr/bin/env python3
"""fault-proxy.py <listen port> <backend port> <log file>: forward HTTP requests to the backend on localhost, but answer
the first request to /api/ that carries a bearer token with 401, once, as the backend does for an expired access token.
Every request is logged as "<METHOD> <path> -> <status>". The token-refresh recipe points the emulator's API port at it
with adb reverse, so the app's single retry after a 401 can be driven without waiting for a real expiry."""
import http.client
import sys
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

listen_port, backend_port, log_path = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
lock = threading.Lock()
state = {'refused': False}
HOP = {'connection', 'keep-alive', 'transfer-encoding', 'te', 'trailer', 'upgrade', 'proxy-authorization', 'proxy-authenticate', 'host', 'content-length'}


def log(line):
    with lock, open(log_path, 'a') as file:
        file.write(line + '\n')


class Proxy(BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'

    def handle_any(self):
        body = self.rfile.read(int(self.headers.get('Content-Length') or 0))
        with lock:
            refuse = not state['refused'] and self.path.startswith('/api/') and self.headers.get('Authorization', '').startswith('Bearer ')
            if refuse:
                state['refused'] = True
        if refuse:
            self.send_response(401)
            self.send_header('Content-Length', '0')
            self.end_headers()
            log(f'{self.command} {self.path} -> 401 (refused by the proxy)')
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
        log(f'{self.command} {self.path} -> {response.status}')

    do_GET = do_POST = do_PUT = do_DELETE = handle_any

    def log_message(self, *args):
        pass


ThreadingHTTPServer(('127.0.0.1', listen_port), Proxy).serve_forever()
