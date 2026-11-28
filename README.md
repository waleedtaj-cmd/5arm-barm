# StoreDesk — Offline POS & Inventory

A Flutter point-of-sale and inventory application designed for small retailers. StoreDesk runs locally with SQLite and does not require an internet connection for day-to-day sales.

## Current capabilities

- Product creation, editing and deletion with barcode and stock quantity.
- Product cost price and category fields (legacy records migrate with cost price 0 and category General).
- Inventory search by product name, barcode or category, with all / low-stock / out-of-stock filters.
- Barcode scanning through `mobile_scanner`.
- Cart stock checks and atomic checkout: bill creation and stock deduction run in one SQLite transaction.
- Fixed or percentage bill discounts, configurable VAT, and Cash / Card / Bank transfer / Wallet payment selection.
- Sales history and PDF receipt reprints.
- Daily sales, bill count, estimated profit, low-stock and out-of-stock dashboard metrics.
- JSON backup / restore, demo data insertion and confirmed store reset.
- English / Arabic locale selection with framework RTL/LTR direction support.

## Stack

- Flutter / Dart
- Riverpod 2
- SQLite via sqflite
- mobile_scanner
- pdf + printing
- intl + uuid

## Architecture

```
lib/
  core/
    config/       White-label defaults
    database/     SQLite schema, migrations, repositories and backup operations
    providers/    App-wide providers
  features/
    dashboard/    Daily sales analytics
    inventory/    Product management and stock filters
    billing/      Scanner, cart and checkout
    bills/        Sales history
    settings/     Language, backup, restore and store maintenance
  models/         Product, Bill and BillItem
  shared/services PDF receipt generation
```

UI reads and mutates data through Riverpod providers. SQLite remains the source of truth. Database schema migrations preserve the existing `pos_app.db` database and add optional columns without dropping existing records.

## Run locally

Requirements:
- Flutter SDK compatible with the Dart constraint in `pubspec.yaml`
- Android Studio / Xcode or another supported Flutter toolchain
- Android device or emulator for camera scanning

```bash
git clone https://github.com/waleedtaj-cmd/Point-Of-Sales.git
cd Point-Of-Sales
flutter pub get
flutter analyze
flutter test
flutter run
```

## White-label customization

Edit `lib/core/config/app_config.dart`:

- `appName` — application display title
- `businessName` — receipt business heading
- `currencyCode` and `currencySymbol` — currency display
- `taxPercent` — default VAT percentage (0 disables VAT)
- `lowStockThreshold` — inventory warning threshold
- `receiptHeader` and `receiptFooter` — receipt notes
- `primaryColor`, `secondaryColor`, `surfaceColor` — brand palette

For Android store branding, update `android/app/src/main/AndroidManifest.xml` and replace launcher icons in `android/app/src/main/res/mipmap-*`. Before publishing a buyer-specific build, choose a unique Android `applicationId` and signing key. Do not reuse the debug signing key for production.

## Database and backup

The database filename remains `pos_app.db` so existing installations upgrade in place. Version 2 adds:
- `products.cost_price` and `products.category`
- `bills.subtotal`, `discount_amount`, `tax_amount`, and `payment_method`

Old bills remain readable; absent payment metadata defaults to Cash. Cost price defaults to 0 for old products.

Settings currently exports a portable JSON backup to the clipboard and restores from pasted JSON. Store reset permanently deletes local products and bills; export a backup first. Sample data is clearly labeled and can be deleted from inventory.

## Important release notes / limitations

- Arabic locale currently activates RTL layout direction and framework localization. Full translation of every app label and Arabic PDF font embedding still need a dedicated localization pass and licensed Arabic font asset before claiming complete Arabic receipt support.
- PDF receipts support A4 and compact 80mm layouts through `PdfService.generateAndOpenBill(bill, compact: true)`. Actual Bluetooth ESC/POS printer integration is not included; printing uses the platform print/share flow.
- JSON backup is clipboard-based in this iteration, not a file-picker workflow. Protect exported backups because they contain business and sales data.
- This is a single-device offline database. There is no cloud synchronization, user authentication, multi-branch support or role-based access control.
- Estimated profit uses the cost price saved on each sold line. Old products with cost price 0 will produce a gross estimate equal to the selling price; update their costs for meaningful profit reporting.
- Run `flutter pub get`, `flutter analyze`, `flutter test` and a release build on the target Flutter SDK before marketplace delivery. No successful build is claimed until CI or a local toolchain verifies it.

## Production checklist

1. Set the buyer's brand, currency, tax and stock threshold in AppConfig.
2. Replace launcher assets and Android application ID.
3. Verify the tax rules and receipt wording for the buyer's jurisdiction.
4. Test camera permissions, barcode scanning, stock conflicts and printer output on physical devices.
5. Test backup and restore with a copy of real data.
6. Configure release signing and privacy disclosures.
7. Run analysis, tests and a signed release build.

