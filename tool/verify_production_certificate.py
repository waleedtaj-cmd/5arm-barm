"""Match apksigner's public certificate fingerprint to the agreed release key."""
import argparse
import json
from pathlib import Path
import re


def verify(report, expected):
    if re.search(r"Android Debug|CI VALIDATION ONLY", report, re.IGNORECASE):
        raise ValueError("A debug or throwaway certificate cannot sign production")
    fingerprints = re.findall(r"^Signer #\d+ certificate SHA-256 digest:\s*([0-9a-fA-F:]+)\s*$", report, re.MULTILINE)
    normalize = lambda value: value.replace(":", "").lower()
    wanted = normalize(expected)
    if not re.fullmatch(r"[0-9a-f]{64}", wanted):
        raise ValueError("Expected certificate SHA-256 fingerprint is invalid")
    if len(fingerprints) != 1 or normalize(fingerprints[0]) != wanted:
        raise ValueError("Production certificate mismatch; refusing to deliver this APK")
    return wanted


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("report")
    parser.add_argument("--identity", default="docs/commercial/production-signing.json")
    args = parser.parse_args()
    identity = json.loads(Path(args.identity).read_text())
    verify(Path(args.report).read_text(), identity["certificate_sha256"])
    print("Production certificate matches the recorded public SHA-256 fingerprint")
