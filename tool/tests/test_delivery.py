import hashlib
import importlib.util
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
import zipfile


def load(name):
    spec = importlib.util.spec_from_file_location(name, Path(__file__).parents[1] / f"{name}.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


delivery = load("create_delivery")
licenses = load("collect_licenses")


class DeliveryTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        subprocess.run(["git", "init", "-q", str(self.root)], check=True)
        subprocess.run(["git", "-C", str(self.root), "config", "user.email", "test@example.invalid"], check=True)
        subprocess.run(["git", "-C", str(self.root), "config", "user.name", "Delivery tests"], check=True)
        (self.root / "pubspec.yaml").write_text("name: test\n")
        subprocess.run(["git", "-C", str(self.root), "add", "."], check=True)
        subprocess.run(["git", "-C", str(self.root), "commit", "-qm", "fixture"], check=True)

    def test_archive_checksums_and_untracked_secrets_excluded(self):
        (self.root / "private.jks").write_bytes(b"synthetic-not-a-key")
        archive = delivery.build(self.root, self.root / "dist")
        with zipfile.ZipFile(archive) as bundle:
            self.assertNotIn("private.jks", bundle.namelist())
            self.assertNotIn(".git/config", bundle.namelist())
            provenance = json.loads(bundle.read("delivery/PROVENANCE.json"))
            self.assertFalse(provenance["private_signing_key_included"])
            for line in bundle.read("delivery/MANIFEST.sha256").decode().splitlines():
                expected, name = line.split("  ", 1)
                self.assertEqual(expected, hashlib.sha256(bundle.read(name)).hexdigest())

    def test_tracked_credentials_block_the_entire_archive(self):
        path = self.root / "private.jks"
        path.write_bytes(b"synthetic-not-a-key")
        subprocess.run(["git", "-C", str(self.root), "add", str(path)], check=True)
        with self.assertRaises(ValueError):
            delivery.build(self.root, self.root / "dist")

    def test_private_key_content_and_symlinks_blocked(self):
        path = self.root / "innocent.txt"
        path.write_text("-----BEGIN " + "PRIVATE KEY-----\nsynthetic\n")
        with self.assertRaises(ValueError):
            delivery.validate_file("innocent.txt", path)
        link = self.root / "link.txt"
        link.symlink_to(path)
        with self.assertRaises(ValueError):
            delivery.validate_file("link.txt", link)

    def test_handover_directory_and_any_dotenv_file_are_blocked(self):
        path = self.root / "recovery-password.txt"
        path.write_text("synthetic fixture only")
        for name in ["private-signing-delivery/recovery-password.txt", "github-signing.env"]:
            with self.assertRaises(ValueError):
                delivery.validate_file(name, path)

    def test_license_inventory_preserves_notices_and_flags_missing(self):
        config_dir = self.root / ".dart_tool"
        config_dir.mkdir()
        package = self.root / "package"
        package.mkdir()
        (package / "LICENSE").write_text("Synthetic fixture notice\n")
        missing = self.root / "missing"
        missing.mkdir()
        config = config_dir / "package_config.json"
        config.write_text(json.dumps({"packages": [{"name": "example", "rootUri": package.as_uri()}, {"name": "missing", "rootUri": missing.as_uri()}]}))
        output = self.root / "notices"
        report = licenses.collect(config, output)
        self.assertFalse(report["legal_clearance"])
        self.assertEqual((output / "example/LICENSE").read_text(), "Synthetic fixture notice\n")
        self.assertEqual(report["packages"][1]["status"], "MISSING-REVIEW-REQUIRED")


if __name__ == "__main__":
    unittest.main()
