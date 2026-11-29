"""Expose Flutter machine-reporter errors as GitHub check annotations.

Keep this a streaming reporter; pipefail in the workflow preserves Flutter's
exit status. No test failures are filtered or treated as successful results.
"""
from collections import deque
import json
import sys

diagnostic_title = sys.argv[1] if len(sys.argv) > 1 else "Flutter test diagnostic"
tail = deque(maxlen=100)

for line in sys.stdin:
    tail.append(line)
    print(line, end="", flush=True)
    try:
        event = json.loads(line)
    except json.JSONDecodeError:
        continue
    if isinstance(event, dict) and event.get("type") == "print":
        message = event.get("message", "")
        if "EXCEPTION CAUGHT" in message:
            for offset in range(0, len(message), 2500):
                chunk = message[offset:offset + 2500]
                escaped = chunk.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")
                print(f"::error title=Flutter widget exception::{escaped}", flush=True)
    if isinstance(event, dict) and event.get("type") == "error":
        detail = str(event.get("error", "Flutter test failed"))
        stack = event.get("stackTrace")
        if stack:
            detail += "\n" + stack
        escaped = detail.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")
        print(f"::error title=Flutter test failure::{escaped}", flush=True)

# Some Flutter versions emit test output outside the JSON protocol. Retain a
# bounded diagnostic tail even when those lines cannot be parsed as events.
diagnostic = "".join(tail)
for offset in range(0, len(diagnostic), 2500):
    chunk = diagnostic[offset:offset + 2500]
    escaped = chunk.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")
    print(f"::notice title={diagnostic_title}::{escaped}", flush=True)
