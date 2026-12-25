#!/usr/bin/env python3
"""relay.py [-f] port dir - catalogue answers kept as files, served on the
loopback: http://127.0.0.1:port/host/path?query is https://host/path?query
as dir has it.  With -f one that dir lacks is fetched and kept, a second
apart from the last to that host; without, it is 503.  So a run of
phil/cite is repeated on the same answers, and with no network.  A kept
answer is a file: the request, its status, and the body, a line each for
the first two."""
import hashlib, http.server, os, sys, threading, time, urllib.error, urllib.request

fetch = sys.argv[1] == '-f'
port, keep = int(sys.argv[-2]), sys.argv[-1]
os.makedirs(keep, exist_ok=True)
last, lock = {}, threading.Lock()

class H(http.server.BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'
    def log_message(self, *a): pass
    def do_GET(self):
        host = self.path[1:].split('/', 1)[0]
        f = os.path.join(keep, host + '.' + hashlib.sha256(self.path.encode()).hexdigest()[:16])
        code, body = 503, b''
        if os.path.exists(f):
            _, code, body = open(f, 'rb').read().split(b'\n', 2)
            code = int(code)
        elif fetch:
            with lock:
                at = last[host] = max(time.time(), last.get(host, 0) + 1.1)
            time.sleep(max(0, at - time.time()))
            r = urllib.request.Request('https:/' + self.path, headers={'User-Agent': 'phil-cite/1'})
            try:
                with urllib.request.urlopen(r, timeout=40) as a:
                    code, body = a.status, a.read()
            except urllib.error.HTTPError as e:
                code, body = e.code, e.read()
            except OSError as e:
                body = str(e).encode()
            if code in (200, 404):
                open(f + '.new', 'wb').write(self.path.encode() + b'\n%d\n' % code + body)
                os.rename(f + '.new', f)
        self.send_response(code)
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

http.server.ThreadingHTTPServer(('127.0.0.1', port), H).serve_forever()
