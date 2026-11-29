# Rebranding Guide — Flow Till

For buyers: how to turn Flow Till into your store's app in under an hour.

## 1. Store identity (5 minutes)

Edit `lib/core/config/app_config.dart`:

```dart
static const String appName = 'Flow Till';        // product name
static const String businessName = 'Your Store';  // shown on receipts
static const String currencyCode = 'USD';         // e.g. USD, EUR, GBP, INR
static const String currencySymbol = '\$';        // e.g. $, €, £, ₹
static const double taxPercent = 0;               // e.g. 0, 5, 20
static const int lowStockThreshold = 5;
static const String receiptHeader = '';           // optional receipt note
static const String receiptFooter = 'Thank you for your purchase';
static const Color primaryColor = Color(0xFF087F8C);
static const Color secondaryColor = Color(0xFF16A36A);
static const Color surfaceColor = Color(0xFFF7F8FC);
```

> Changing the currency symbol does not convert old sales amounts. Set the
> currency before you start recording real sales.

## 2. Android branding (15 minutes)

- App label: `android/app/src/main/AndroidManifest.xml` → `android:label`
- Launcher icons: replace files in `android/app/src/main/res/mipmap-*/`
- Package ID: `android/app/build.gradle.kts` → `applicationId` and `namespace`
  - Default: `com.flowtill.pos`
  - **Use a unique ID per buyer** (e.g. `com.yourstore.pos`). The Play Store
    rejects duplicate IDs.
- Signing: create your own keystore and configure release signing.
  Never ship the debug key.

## 3. iOS branding (optional)

- Display name: `ios/Runner/Info.plist` → `CFBundleDisplayName`
- Bundle ID: set in Xcode (`PRODUCT_BUNDLE_IDENTIFIER`) to match your
  Apple Developer account.

## 4. Receipts & tax

- Paper size is saved per device in Settings (58 mm / 80 mm / A4).
- Tax is applied from `AppConfig.taxPercent` at checkout. Verify the rate
  and receipt wording against your local tax rules.
- Printing uses the system print dialog. Test with your actual printer
  before launch — no Bluetooth/USB ESC/POS driver is included.

## 5. Data safety

- Export a JSON backup from Settings before any reset or migration.
- Backups go to the clipboard — paste them into a safe file outside the app.
- The database file is `pos_app.db` on the device. Upgrades preserve data.

## 6. Pre-launch test (30 minutes)

1. Fresh install → add a product → sell it offline (airplane mode on).
2. Scan a barcode → verify stock drops by exactly one.
3. Try to sell more than stock → sale must be rejected, cart preserved.
4. Apply a discount + tax → verify totals on screen and on the PDF.
5. Preview/print a receipt at 58 mm, 80 mm, and A4.
6. Backup → reset → restore → verify products and receipts return.
7. Switch light/dark/system theme → restart app → verify it persists.

## 7. Publish

1. `flutter analyze && flutter test`
2. `flutter build apk --release` (signed) or `flutter build appbundle --release`
3. Upload to Play Console with your unique `applicationId`, privacy policy,
   and data-safety declarations (local-only data, camera permission for scanning).
