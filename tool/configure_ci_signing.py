"""Configure signing from protected Actions secrets without printing values."""
import base64
import binascii
import os
from pathlib import Path
import re
import sys

REQUIRED = ("KEYSTORE_BASE64", "ANDROID_KEYSTORE_PASSWORD", "ANDROID_KEY_ALIAS", "ANDROID_KEY_PASSWORD")


def configure(environment):
    missing = [name for name in REQUIRED if not environment.get(name, "").strip()]
    if missing:
        raise ValueError("Missing protected signing secrets: " + ", ".join(missing))
    app_id = environment.get("BUYER_APPLICATION_ID", "")
    if not re.fullmatch(r"[A-Za-z][A-Za-z0-9_]*(?:\.[A-Za-z][A-Za-z0-9_]*){2,}", app_id):
        raise ValueError("Invalid buyer applicationId")
    # Environment files use one assignment per line. Reject control characters
    # rather than permitting a secret value to inject another assignment.
    for name in REQUIRED[1:]:
        if any(ord(c) < 32 or ord(c) == 127 for c in environment[name]):
            raise ValueError("Signing values must not contain control characters")
    try:
        data = base64.b64decode("".join(environment["KEYSTORE_BASE64"].split()), validate=True)
    except (ValueError, binascii.Error) as error:
        raise ValueError("The keystore secret is not valid base64") from error
    if not data or len(data) > 1024 * 1024:
        raise ValueError("Invalid keystore size")
    path = Path(environment["RUNNER_TEMP"]) / "customer-signing.p12"
    descriptor = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(descriptor, "wb") as handle:
        handle.write(data)
    values = {"ANDROID_KEYSTORE_PATH": str(path), "ORG_GRADLE_PROJECT_posApplicationId": app_id}
    values.update({name: environment[name] for name in REQUIRED[1:]})
    with Path(environment["GITHUB_ENV"]).open("a") as handle:
        for name, value in values.items():
            handle.write(f"{name}={value}\n")
    print("Protected signing material configured; values are not logged")
    return path


if __name__ == "__main__":
    try:
        configure(os.environ)
    except (ValueError, OSError) as error:
        print(f"Signing setup blocked: {error}", file=sys.stderr)
        raise SystemExit(1)
