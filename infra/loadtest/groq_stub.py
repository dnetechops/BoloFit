#!/usr/bin/env python3
"""Stand-in for Groq during load tests (M33). Never use real Groq for load: it costs money and
hits Groq's own rate limits. OpenAI-compatible: /audio/transcriptions and /chat/completions.

  GROQ_STUB_PARSE_MS=1200 GROQ_STUB_STT_MS=500 python3 infra/loadtest/groq_stub.py 8099

Latency defaults are rough guesses for Groq; set them from real `duration_ms` in groq_calls.
The reply is a fixed, schema-valid draft (2 roti, dal, curd) with token usage shaped like real parses.
"""
import json
import os
import random
import sys
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PARSE_MS = int(os.environ.get("GROQ_STUB_PARSE_MS", "1200"))
STT_MS = int(os.environ.get("GROQ_STUB_STT_MS", "500"))
JITTER = float(os.environ.get("GROQ_STUB_JITTER", "0.25"))  # +/- 25 %

ENTRY = {
    "type": "meal", "logged_at": None, "meal_slot": "lunch",
    "food_items": [
        {"name": "roti", "qty": 2, "unit": None},
        {"name": "dal", "qty": 1, "unit": "bowl"},
        {"name": "curd", "qty": 1, "unit": "bowl"},
    ],
    "exercise_name": None, "duration_min": None, "distance_km": None, "sets": None, "reps": None,
    "weight_kg": None, "water_ml": None, "sleep_hours": None, "note": None,
}
DRAFT = {"entries": [ENTRY], "schedule_changes": [], "unclear": []}


def wait(ms):
    time.sleep(max(0, ms * (1 + random.uniform(-JITTER, JITTER))) / 1000)


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *args):  # quiet
        pass

    def reply(self, body):
        data = json.dumps(body).encode()
        self.send_response(200)
        self.send_header("content-type", "application/json")
        self.send_header("content-length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_POST(self):
        size = int(self.headers.get("content-length", 0))
        self.rfile.read(size)
        if self.path.endswith("/audio/transcriptions"):
            wait(STT_MS)
            return self.reply({"text": "Lunch mein do roti, dal aur dahi."})
        wait(PARSE_MS)
        prompt = max(1, size // 4)  # ~4 characters per token
        self.reply({
            "id": "stub", "object": "chat.completion", "model": "stub",
            "choices": [{"index": 0, "finish_reason": "stop",
                         "message": {"role": "assistant", "content": json.dumps(DRAFT)}}],
            "usage": {"prompt_tokens": prompt, "completion_tokens": 160, "total_tokens": prompt + 160},
        })


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8099
    print(f"Groq stub on 127.0.0.1:{port} (parse {PARSE_MS} ms, speech {STT_MS} ms)", flush=True)
    ThreadingHTTPServer(("127.0.0.1", port), Handler).serve_forever()
