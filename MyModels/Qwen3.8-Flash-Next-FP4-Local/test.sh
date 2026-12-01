#!/usr/bin/env bash
# Tests with curl, run on the DGX itself: health, model list, chat and tool call.
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

echo "== 1. health (expect HTTP 200)"
curl -sS -i -m 10 "$API/health" | head -1 || exit 1

echo "== 2. models"
curl -sS -m 10 "$API/v1/models" | python3 -m json.tool | head -12

echo "== 3. chat (the answer is in content; the thinking is in reasoning)"
curl -sS -m 600 "$API/v1/chat/completions" -H 'Content-Type: application/json' -d "{
  \"model\": \"$MODEL\",
  \"messages\": [{\"role\": \"user\", \"content\": \"Reply with a short greeting.\"}],
  \"max_tokens\": 4096
}" | python3 -c '
import sys, json
r = json.load(sys.stdin)
print("reply:", (r["choices"][0]["message"].get("content") or "").strip())
print("usage:", r["usage"])'

echo "== 4. tool call (expect finish_reason: tool_calls)"
curl -sS -m 600 "$API/v1/chat/completions" -H 'Content-Type: application/json' -d "{
  \"model\": \"$MODEL\",
  \"messages\": [{\"role\": \"user\", \"content\": \"Use get_weather to look up the weather in Boston.\"}],
  \"tools\": [{\"type\": \"function\", \"function\": {
    \"name\": \"get_weather\", \"description\": \"Get current weather for a location.\",
    \"parameters\": {\"type\": \"object\", \"properties\": {\"location\": {\"type\": \"string\"}}, \"required\": [\"location\"]}}}],
  \"tool_choice\": \"auto\",
  \"max_tokens\": 4096
}" | python3 -c '
import sys, json
c = json.load(sys.stdin)["choices"][0]
print("finish_reason:", c["finish_reason"])
print("tool_calls:", json.dumps(c["message"].get("tool_calls"))[:300])'
