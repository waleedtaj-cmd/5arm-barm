#!/usr/bin/env bash
# CI validation ONLY. The private key and signed APK are deleted, not delivered.
set -euo pipefail
if [[ "${GITHUB_ACTIONS:-}" != "true" ]]; then
  echo 'This throwaway-key validation is for GitHub Actions, not customer signing.' >&2
  exit 1
fi
work=$(mktemp -d)
trap 'rm -rf "$work"; rm -f build/app/outputs/flutter-apk/app-release.apk build/app/outputs/apk/release/app-release.apk' EXIT
password=$(openssl rand -hex 24)
echo "::add-mask::$password"
export ANDROID_KEYSTORE_PATH="$work/ci-validation.p12"
export ANDROID_KEYSTORE_PASSWORD="$password"
export ANDROID_KEY_PASSWORD="$password"
export ANDROID_KEY_ALIAS=ci-validation
keytool -genkeypair -noprompt -storetype PKCS12 \
  -keystore "$ANDROID_KEYSTORE_PATH" -alias "$ANDROID_KEY_ALIAS" \
  -storepass:env ANDROID_KEYSTORE_PASSWORD -keypass:env ANDROID_KEY_PASSWORD \
  -keyalg RSA -keysize 3072 -validity 2 \
  -dname 'CN=CI VALIDATION ONLY, O=Not a customer release, C=EG'
flutter build apk --release
apk=build/app/outputs/flutter-apk/app-release.apk
apksigner=$(find "$ANDROID_HOME/build-tools" -name apksigner -type f | sort -V | tail -1)
"$apksigner" verify --verbose --print-certs "$apk" > "$work/certificate.txt"
grep -q 'CI VALIDATION ONLY' "$work/certificate.txt"
! grep -q 'CN=Android Debug' "$work/certificate.txt"
debuggable=$("$ANDROID_HOME/cmdline-tools/latest/bin/apkanalyzer" manifest debuggable "$apk")
[[ "$debuggable" == false ]]
mkdir -p build/sale-reports
printf '%s\n' \
  'Optimized release build: PASS' \
  'APK signature verification: PASS (throwaway CI validation certificate)' \
  'android:debuggable: false' \
  'Missing-credentials release build: blocked by explicit guard' \
  'Customer production key: NOT configured or supplied by this check' \
  'Physical-device/printer and real upgrade-data preservation: manual acceptance still required' \
  > build/sale-reports/release-validation.txt
