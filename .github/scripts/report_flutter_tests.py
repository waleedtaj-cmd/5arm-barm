"""Expose Flutter machine-reporter errors as GitHub check annotations.

Keep this a streaming reporter; pipefail in the workflow preserves Flutter's
exit status. No test failures are filtered or treated as successful results.
"""
import json
import sys

for line in sys.stdin:
    print(line, end="", flush=True)
    try:
        event = json.loads(line)
    except json.JSONDecodeError:
        continue
    if event.get("type") == "error":
        detail = str(event.get("error", "Flutter test failed"))
        stack = event.get("stackTrace")
        if stack:
            detail += "\n" + stack
        escaped = detail.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")
        print(f"::error title=Flutter test failure::{escaped}", flush=True)
