"""Build a checksummed source handoff from tracked files, never private keys/data."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import zipfile

SECRET_SUFFIXES = {".jks", ".keystore", ".p12", ".pfx", ".pem", ".key", ".db", ".sqlite", ".sqlite3", ".apk", ".aab", ".log", ".env"}
EXCLUDED_PARTS = {".git", ".dart_tool", "build", "dist", ".venv", "node_modules", ".gradle", "Pods", "private-signing-delivery"}


def validate_file(name, path):
    relative = Path(name)
    if relative.is_absolute() or ".." in relative.parts or path.is_symlink():
        raise ValueError(f"Unsafe source path: {name}")
    if set(relative.parts) & EXCLUDED_PARTS or relative.suffix.lower() in SECRET_SUFFIXES:
        raise ValueError(f"Generated/private file must not be tracked or delivered: {name}")
    if relative.name in {"key.properties", "local.properties", ".env", ".DS_Store"} or relative.name.startswith(".env.") or ".db-" in relative.name:
        raise ValueError(f"Private file must not be delivered: {name}")
    data = path.read_bytes()
    if b"\x00" not in data[:4096]:
        if re.search(rb"-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----", data) or re.search(rb"gh[pousr]_[A-Za-z0-9]{36,}", data):
            raise ValueError(f"Potential credential in {name}; review before delivery")
    return data


def build(root, output, reports=None, notices=None):
    root, output = Path(root).resolve(), Path(output).resolve()
    names = subprocess.check_output(["git", "ls-files", "-z"], cwd=root).decode().split("\0")
    source_commit = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=root, text=True).strip()
    files = {name: validate_file(name, root / name) for name in names if name}
    for label, directory in [("verification", reports), ("third-party-notices", notices)]:
        if directory:
            for path in sorted(Path(directory).rglob("*")):
                if path.is_file():
                    name = f"delivery/{label}/{path.relative_to(directory).as_posix()}"
                    files[name] = validate_file(name, path)
    files["delivery/PROVENANCE.json"] = (json.dumps({
        "source_commit": source_commit,
        "private_signing_key_included": False,
        "customer_database_included": False,
        "rights_transfer_granted_by_this_archive": False,
        "dependency_lock": "pubspec.lock is the resolved CI working-copy lockfile when packaged after flutter pub get",
        "manual_acceptance": "See docs/commercial/ACCEPTANCE_AR.md; automated checks do not establish legal ownership or hardware readiness",
    }, indent=2) + "\n").encode()
    files["delivery/MANIFEST.sha256"] = "".join(f"{hashlib.sha256(data).hexdigest()}  {name}\n" for name, data in sorted(files.items())).encode()
    output.mkdir(parents=True, exist_ok=True)
    destination = output / "5arm-barm-buyer-source-kit.zip"
    with zipfile.ZipFile(destination, "w", zipfile.ZIP_DEFLATED) as archive:
        for name, data in sorted(files.items()):
            entry = zipfile.ZipInfo(name, date_time=(1980, 1, 1, 0, 0, 0))
            entry.compress_type = zipfile.ZIP_DEFLATED
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, data)
    checksum = hashlib.sha256(destination.read_bytes()).hexdigest()
    (output / "SHA256SUMS.txt").write_text(f"{checksum}  {destination.name}\n")
    print(f"Created {destination.name} from {len(files)} files; no private signing key is included")
    return destination


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", default=".")
    parser.add_argument("--output", required=True)
    parser.add_argument("--reports")
    parser.add_argument("--notices")
    args = parser.parse_args()
    build(args.root, args.output, args.reports, args.notices)
