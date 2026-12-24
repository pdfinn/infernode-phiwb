# fakecatalogue.py port works [refusing] - the catalogues lib/phil/sources
# names, answering in their own shapes from a table of works
# (data/cite/works.tsv), as /host/path on the loopback; the one named as
# refusing answers 429.  cite_test.sh points phil/cite at it.
import json, re, sys, urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
W = []
for l in open(sys.argv[2], encoding='utf-8'):
    if l[0] != '#':
        W.append(['' if x == '-' else x.replace('\\n', '\n') for x in l.rstrip('\n').split('\t')])
refusing = sys.argv[3] if len(sys.argv) > 3 else ''

def words(s): return set(re.findall(r'[a-z]{4,}', s.lower()))

def cr(w):
    d = {'DOI': w[7], 'title': [w[2]], 'type': 'journal-article', 'container-title': [w[4]], 'volume': w[5], 'page': w[6],
         'author': [{'given': a.rsplit(' ', 1)[0], 'family': a.rsplit(' ', 1)[1]} for a in w[1].split(';')],
         'issued': {'date-parts': [[int(w[3])]]}}
    if w[8] == 'retracted':
        d['updated-by'] = [{'type': 'retraction', 'DOI': '10.1/x'}]
    return d

class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_GET(self):
        u = urllib.parse.urlsplit(self.path); host, path = u.path[1:].split('/', 1)
        q = urllib.parse.unquote_plus(u.query)
        hits = lambda c, n: [w for w in W if w[0] == c and len(words(q) & words(w[2])) >= n]
        code, d = 200, {}
        if refusing and refusing in host:
            code = 429
        elif path.startswith('works/'):
            w = [w for w in W if w[7] and w[7][5:] == path.rsplit('/', 1)[1]]
            if w: d = {'message': cr(w[0])}
            else: code = 404
        elif path.startswith('api/handles/'):
            d = {'responseCode': 100}
        elif 'crossref' in host:
            d = {'message': {'items': [cr(w) for w in hits('crossref', 1)]}}
        elif 'openlibrary' in host:
            d = {'docs': [{'key': '/works/OL%dW' % i, 'title': w[2], 'author_name': w[1].split(';'), 'publish_year': [int(y) for y in w[3].split(',')]} for i, w in enumerate(hits('openlibrary', 1))]}
        else:
            d = {'results': [{'doi': w[7], 'display_name': w[2], 'publication_year': int(w[3]), 'type': 'book', 'is_retracted': False, 'primary_location': None,
                              'biblio': {'volume': None, 'first_page': None}, 'authorships': [{'author': {'display_name': a}} for a in w[1].split(';') if a]} for w in hits('openalex', 1)]}
        b = json.dumps(d).encode()
        self.send_response(code); self.send_header('Content-Length', str(len(b))); self.end_headers(); self.wfile.write(b)

ThreadingHTTPServer(('127.0.0.1', int(sys.argv[1])), H).serve_forever()
