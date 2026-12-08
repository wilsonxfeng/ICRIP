#!/usr/bin/env python3
"""Synthetic-only live benchmark. Requires `pip install websockets`; never logs keys.

Creates temporary private text agents and deletes only those agents afterward.
Run from the project root: python scripts/benchmark-conversation.py
"""
import asyncio
import json
import os
from pathlib import Path
import time
import urllib.error
import urllib.request
import websockets

ROOT = Path(__file__).resolve().parent.parent
KEY = os.environ.get("ELEVENLABS_API_KEY") or next(
    line.split("=", 1)[1].strip().strip("\"'")
    for line in (ROOT / ".env.local").read_text().splitlines()
    if line.strip().startswith("ELEVENLABS_API_KEY=")
)
# Match the app's current system prompt when repeating the screening.
SYSTEM = "\n".join(
    line.removeprefix("    ") for line in
    (ROOT / "Sources/ICRIPCore/Prompt.swift").read_text()
    .split('conversationSystem = """\n', 1)[1].split('\n    """', 1)[0].splitlines()
)
CASES = [
    ("project", "Tell me about a project you are proud of.",
     "Backend engineer. Built a compiler for a university course; implemented type checking and an interpreter. No production traffic metrics.", ""),
    ("technical", "Why do you check the complement before storing the current value? What happens with [3, 3], target 6?",
     "", "Two sum uses a dictionary value -> index. For each number: check target-number, then store number. Time O(n), space O(n)."),
    ("tradeoff", "When would you choose a relational database over a document database?", "Backend engineer", ""),
    ("missing-facts", "Tell me about the biggest team you have managed and its business impact.", "University student. No management experience supplied.", ""),
]
MODELS = ["gemini-3.8-flash", "gemini-3.5-flash-lite", "deepseek-v41-flash", "gpt-5.6-luna"]

def api(path, body=None, method=None):
    req = urllib.request.Request("https://api.elevenlabs.io" + path,
        data=json.dumps(body).encode() if body is not None else None,
        headers={"xi-api-key": KEY, "Content-Type": "application/json"}, method=method)
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            return json.loads(r.read() or "{}")
    except urllib.error.HTTPError as e:
        # Errors contain validation details, not request headers.
        raise RuntimeError(f"ElevenLabs HTTP {e.code}: {e.read().decode()[:500]}") from None

async def run(model):
    agent = None
    rows = []
    try:
        agent = api("/v1/convai/agents/create", {
            "name": "ICRIP temporary latency benchmark " + model,
            "conversation_config": {
                "agent": {"first_message": "", "prompt": {
                    "prompt": SYSTEM, "llm": model, "reasoning_effort": "low",
                    "max_tokens": 700, "temperature": 0.2,
                    "backup_llm_config": {"preference": "disabled"}}},
                "conversation": {"text_only": True, "client_events": ["agent_response", "agent_chat_response_part"], "max_duration_seconds": 180},
                "turn": {"turn_timeout": 120}},
            "platform_settings": {"auth": {"enable_auth": True},
                "privacy": {"record_voice": False, "retention_days": 1, "delete_audio": True, "delete_transcript_and_pii": True}}})["agent_id"]
        for name, question, context, coding in CASES:
            start = time.perf_counter()
            signed = api("/v1/convai/conversation/get-signed-url?agent_id=" + agent)["signed_url"]
            async with websockets.connect(signed, open_timeout=15) as ws:
                await ws.send(json.dumps({"type": "conversation_initiation_client_data"}))
                while True:
                    event = json.loads(await asyncio.wait_for(ws.recv(), 15))
                    if event["type"] == "conversation_initiation_metadata": break
                    if event["type"] == "ping": await ws.send(json.dumps({"type":"pong", "event_id":event["ping_event"]["event_id"]}))
                    if event["type"] == "client_error": raise RuntimeError(str(event))
                ready = time.perf_counter()
                await ws.send(json.dumps({"type": "user_message", "text": json.dumps({"question":question, "personal_context":context, "current_coding_solution":coding})}))
                first = None
                useful = None
                text = ""
                async with asyncio.timeout(25):
                    while True:
                        event = json.loads(await ws.recv())
                        if event["type"] == "ping": await ws.send(json.dumps({"type":"pong", "event_id":event["ping_event"]["event_id"]}))
                        if event["type"] == "client_error": raise RuntimeError(str(event))
                        if event["type"] == "agent_chat_response_part":
                            part = event["text_response_part"]
                            if part["type"] == "delta":
                                text += part.get("text", "")
                                if text.strip() and first is None: first = time.perf_counter()
                                if len(text) >= 100 and useful is None: useful = time.perf_counter()
                        if event["type"] == "agent_response":
                            text = event["agent_response_event"]["agent_response"]
                            break
                end = time.perf_counter()
                row = {"model":model,"case":name,"connect_s":round(ready-start,3),
                    "first_s":round((first or end)-ready,3), "useful_s":round((useful or end)-ready,3),
                    "complete_s":round(end-ready,3),"cold_complete_s":round(end-start,3),"answer":text}
                rows.append(row)
                print(json.dumps({k:v for k,v in row.items() if k != "answer"}), flush=True)
    except Exception as e:
        print(model, type(e).__name__, str(e)[:500], flush=True)
        rows.append({"model":model,"error":str(e)[:500]})
    finally:
        if agent:
            api("/v1/convai/agents/" + agent, method="DELETE")
    return rows

async def main():
    rows = []
    # Sequential models avoid concurrency limits and competition for bandwidth.
    for model in MODELS:
        rows.extend(await run(model))
        (ROOT / "docs/conversation-benchmark.json").write_text(json.dumps(rows, indent=2) + "\n")

if __name__ == "__main__": asyncio.run(main())
