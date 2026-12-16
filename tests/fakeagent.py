# fakeagent.py log script [judgereply] - a scripted model for
# tests/agent_test.sh and tests/drive_test.sh: an OpenAI-compatible
# chat endpoint (llmsrv -b openai) that plays an agent's turns from
# script, turn n answering a conversation with n assistant messages in
# it.  script is a JSON list of turns, or an object of lists keyed by
# persona ("philosopher", "objector"), chosen by the persona's first
# words in the system message.  A turn is {"tools": [[name, args], ...]}
# (args a string, sent as {"args": ...}, or an object) or
# {"content": text}.  A request from phil/judge's reader (its
# instructions are its system message) is answered with judgereply.
# Past its script a persona says its last turn's words again.
# Every request is a line of log.  Prints the port it listens on.
import json, sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

LOG = sys.argv[1]
SCRIPT = json.load(open(sys.argv[2], encoding="utf-8"))
JUDGE = open(sys.argv[3], encoding="utf-8").read() if len(sys.argv) > 3 else "possible yes: it could"
PERSONAS = {"philosopher": "You are a philosopher working a problem",
            "objector": "You are an objector"}

def text(m):
    c = m.get("content") or ""
    if isinstance(c, list):
        c = " ".join(x.get("text", "") for x in c)
    return c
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
        system = " ".join(text(m) for m in msgs if m.get("role") == "system")
        who = "judge" if "You judge whether a situation could happen" in system else ""
        script = SCRIPT
        if isinstance(SCRIPT, dict):
            script = []
            for name, words in PERSONAS.items():
                if words in system:
                    who, script = name, SCRIPT.get(name, [])
        with open(LOG, "a") as f:
            f.write(json.dumps({"who": who, "turn": turn, "body": req}) + "\n")
        calls = []
        content = ""
        if who == "judge":
            content = JUDGE
        elif turn < len(script):
            t = script[turn]
            content = t.get("content", "")
            for i, (name, args) in enumerate(t.get("tools", [])):
                calls.append({"id": "call_%d_%d" % (turn, i), "type": "function",
                              "function": {"name": name, "arguments": json.dumps(
                                  args if isinstance(args, dict) else {"args": args})}})
        elif script and "content" in script[-1] and not script[-1].get("tools"):
            content = script[-1]["content"]	# the last word, again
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
