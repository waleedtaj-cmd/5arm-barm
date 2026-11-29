"""Collect resolved Dart/Flutter dependency notices without network requests.

This inventory is evidence for review, NOT a legal clearance or an inventory of
all native Android/Maven/MLKit dependencies. Keep upstream notices intact.
"""
import argparse
import json
from pathlib import Path
from urllib.parse import unquote, urlparse

NOTICE_NAMES = {"license", "license.md", "license.txt", "licence", "copying", "notice", "notice.txt", "copyright"}


def collect(config_path, output):
    config_path, output = Path(config_path).resolve(), Path(output)
    config = json.loads(config_path.read_text())
    output.mkdir(parents=True, exist_ok=True)
    inventory = []
    for package in config["packages"]:
        if package["name"] == "store_desk":
            continue  # Seller's project rights must be established separately.
        uri = urlparse(package["rootUri"])
        root = Path(unquote(uri.path)) if uri.scheme == "file" else (config_path.parent / unquote(package["rootUri"])).resolve()
        if uri.scheme not in ("", "file"):
            raise ValueError("Non-local package URI; refusing remote license lookup")
        files = sorted(p for p in root.iterdir() if p.is_file() and p.name.lower() in NOTICE_NAMES)
        if not files:
            # Flutter SDK packages often inherit the SDK root's BSD license.
            for ancestor in list(root.parents)[:3]:
                if (ancestor / "bin/flutter").is_file() and (ancestor / "LICENSE").is_file():
                    files = [ancestor / "LICENSE"]
                    break
        names = []
        for path in files:
            destination = output / package["name"] / path.name
            destination.parent.mkdir(parents=True, exist_ok=True)
            destination.write_bytes(path.read_bytes())
            names.append(f'{package["name"]}/{path.name}')
        inventory.append({"package": package["name"], "notice_files": names, "status": "notice-collected-review-required" if names else "MISSING-REVIEW-REQUIRED"})
    report = {"scope": "resolved Dart/Flutter packages, including development tools", "legal_clearance": False, "native_android_dependencies_reviewed": False, "packages": inventory}
    (output / "inventory.json").write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n")
    return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--config", default=".dart_tool/package_config.json")
    parser.add_argument("--output", required=True)
    args = parser.parse_args()
    report = collect(args.config, args.output)
    missing = sum(not row["notice_files"] for row in report["packages"])
    print(f'Collected notices for {len(report["packages"])} resolved packages; {missing} require missing-notice review. No legal clearance claimed.')
