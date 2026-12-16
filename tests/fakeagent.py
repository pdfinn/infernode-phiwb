# fakeagent.py log script - a scripted model for tests/agent_test.sh:
# an OpenAI-compatible chat endpoint (llmsrv -b openai) that plays an
# agent's turns from script, a JSON list, turn n answering a
# conversation with n assistant messages in it.  A turn is
# {"tools": [[name, args], ...]} (args a string, sent as {"args": ...},
# or an object) or {"content": text}.  Every request is a line of log.
# Prints the port it listens on.
import json, sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

LOG = sys.argv[1]
SCRIPT = json.load(open(sys.argv[2], encoding="utf-8"))
open(LOG, "w").close()

class H(BaseHTTPRequestHandler):
    def send(self, code, body, ctype="application/json"):
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        self.send(200, json.dumps({"data": [{"id": "fake-model"}]}).encode())

    def do_POST(self):
        n = int(self.headers.get("Content-Length", 0))
        req = json.loads(self.rfile.read(n) or b"{}")
        if not self.path.endswith("/chat/completions"):
            return self.send(404, b"{}")
        msgs = req.get("messages", [])
        turn = sum(1 for m in msgs if m.get("role") == "assistant")
        with open(LOG, "a") as f:
            f.write(json.dumps({"turn": turn, "body": req}) + "\n")
        calls = []
        content = ""
        if turn < len(SCRIPT):
            t = SCRIPT[turn]
            content = t.get("content", "")
            for i, (name, args) in enumerate(t.get("tools", [])):
                calls.append({"id": "call_%d_%d" % (turn, i), "type": "function",
                              "function": {"name": name, "arguments": json.dumps(
                                  args if isinstance(args, dict) else {"args": args})}})
        else:
            content = "Done."
        finish = "tool_calls" if calls else "stop"
        usage = {"prompt_tokens": 10, "completion_tokens": 5, "total_tokens": 15}
        if req.get("stream"):
            delta = {"role": "assistant"}
            if content:
                delta["content"] = content
            if calls:
                delta["tool_calls"] = [dict(c, index=i) for i, c in enumerate(calls)]
            events = [{"choices": [{"index": 0, "delta": delta, "finish_reason": None}]},
                      {"choices": [{"index": 0, "delta": {}, "finish_reason": finish}], "usage": usage}]
            out = ("".join("data: " + json.dumps(e) + "\n\n" for e in events) + "data: [DONE]\n\n").encode()
            return self.send(200, out, "text/event-stream")
        msg = {"role": "assistant", "content": content or None}
        if calls:
            msg["tool_calls"] = calls
        self.send(200, json.dumps({"choices": [{"index": 0, "message": msg, "finish_reason": finish}],
                                   "usage": usage}).encode())

    def log_message(self, *a):
        pass

s = ThreadingHTTPServer(("127.0.0.1", 0), H)
print(s.server_address[1], flush=True)
s.serve_forever()
