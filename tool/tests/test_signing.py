import base64
import importlib.util
from pathlib import Path
import tempfile
import unittest

spec = importlib.util.spec_from_file_location("configure_ci_signing", Path(__file__).parents[1] / "configure_ci_signing.py")
signing = importlib.util.module_from_spec(spec)
spec.loader.exec_module(signing)


class SigningTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.environment = {"KEYSTORE_BASE64": base64.b64encode(b"synthetic fixture, not a real key").decode(), "ANDROID_KEYSTORE_PASSWORD": "fixture-only", "ANDROID_KEY_ALIAS": "fixture-only", "ANDROID_KEY_PASSWORD": "fixture-only", "BUYER_APPLICATION_ID": "com.example.buyer", "RUNNER_TEMP": str(self.root), "GITHUB_ENV": str(self.root / "environment")}

    def test_missing_secrets_fail_without_writing_files(self):
        self.environment["ANDROID_KEY_PASSWORD"] = ""
        with self.assertRaises(ValueError):
            signing.configure(self.environment)
        self.assertFalse((self.root / "customer-signing.p12").exists())

    def test_invalid_base64_and_environment_injection_blocked(self):
        self.environment["KEYSTORE_BASE64"] = "not base64!"
        with self.assertRaises(ValueError):
            signing.configure(self.environment)
        self.environment["ANDROID_KEY_PASSWORD"] = "value\nINJECTED=bad"
        with self.assertRaises(ValueError):
            signing.configure(self.environment)

    def test_credentials_created_private_and_not_overwritten(self):
        path = signing.configure(self.environment)
        self.assertEqual(path.stat().st_mode & 0o777, 0o600)
        self.assertIn("ORG_GRADLE_PROJECT_posApplicationId=com.example.buyer", (self.root / "environment").read_text())
        with self.assertRaises(FileExistsError):
            signing.configure(self.environment)

    def test_release_has_no_debug_fallback(self):
        root = Path(__file__).parents[2]
        source = (root / "android/app/build.gradle.kts").read_text()
        self.assertIn("RELEASE_SIGNING_REQUIRED", source)
        self.assertIn("RELEASE_SIGNING_DEBUG_KEY", source)
        self.assertNotIn('signingConfigs.getByName("debug")', source)


if __name__ == "__main__":
    unittest.main()
