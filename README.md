# 5arm-barm — Offline POS & Inventory

A Flutter point-of-sale and inventory application designed for small retailers. 5arm-barm runs locally with SQLite and does not require an internet connection for day-to-day sales.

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
- Arabic-first and English app labels with RTL/LTR support, bundled Noto fonts and Egyptian pound (EGP) display.
- Searchable sale catalog, category filters and real best-seller shortcuts alongside barcode scanning.
- Persistent language, light/dark/system theme and 58 mm / 80 mm / A4 receipt preferences.

See [the UI/UX implementation and validation report (Arabic)](docs/pos-ui-upgrade.md) for the file map, safety constraints and Android acceptance checklist.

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
- Flutter SDK **3.50.1** (pinned in `.flutter-version` and CI), Java 17 and Android SDK
- Android Studio / Xcode or another supported Flutter toolchain
- Android device or emulator for camera scanning

```bash
git clone https://github.com/waleedtaj-cmd/5arm-barm.git
cd 5arm-barm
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

- App-owned labels are available in Arabic and English. PDFs embed local SIL OFL Arabic/Latin fonts and use RTL for Arabic. Visual shaping, pagination and physical printer output still require validation on the target Android device. Product names and custom categories remain user data.
- PDF receipts support 58 mm, 80 mm and A4 through the saved preference or `PdfService.generateAndOpenBill(bill, paperSize: 'A4')`. Printing continues to use the platform system preview/print dialog; no Bluetooth/USB ESC/POS integration is included.
- JSON backup is clipboard-based in this iteration, not a file-picker workflow. Protect exported backups because they contain business and sales data.
- This is a single-device offline database. There is no cloud synchronization, user authentication, multi-branch support or role-based access control.
- Estimated profit uses the cost price saved on each sold line. Old products with cost price 0 will produce a gross estimate equal to the selling price; update their costs for meaningful profit reporting.
- Analysis, Flutter tests, mixed-language PDF extraction and the Android debug build passed on [CI for commit 176869a](https://github.com/waleedtaj-cmd/5arm-barm/actions/runs/46212606905). The source-sale tooling and release-signing checks require their own green run on the delivery commit. Automated checks do not replace physical-device, printer, update-data preservation or legal acceptance.

## Production checklist

1. Set the buyer's brand, currency, tax and stock threshold in AppConfig.
2. Replace launcher assets and Android application ID.
3. Verify the tax rules and receipt wording for the buyer's jurisdiction.
4. Test camera permissions, barcode scanning, stock conflicts and printer output on physical devices.
5. Test backup and restore with a copy of real data.
6. Configure release signing and privacy disclosures.
7. Run analysis, tests and a signed release build.


## Store name and mixed-language receipt fix (1.0.1 preview)

Use **Settings → Store details → Store name → Save store name** (العربية: الإعدادات ← بيانات المتجر ← اسم المتجر). The name is stored locally in the existing settings table and appears in the dashboard header, the platform app title and newly generated receipt PDFs, including reprints. Saving updates the in-app title immediately; restarting reloads the saved name. The Android launcher label/package identity remains 5arm-barm. Existing product/bill JSON backups do not include app preferences; changing the name does not modify historical bill rows.

Arabic receipts now isolate Arabic and Latin/numeric text runs instead of making every string inherit RTL. CI checks actual PDF text layout on 58 mm, 80 mm and A4 in addition to Flutter tests.

A manual **Flutter CI** run on the feature branch can take `release_tag=v1.0.1-preview.1` to publish a GitHub prerelease only after analysis, tests, PDF text-layout checks and the APK build succeed. The release contains a **Debug APK**, not a production-signed build, and a SHA-256 checksum. Back up your data before replacing an installed app: debug signing certificates can differ between runners and prevent an in-place update. Publishing a preview does not merge code into `main`.

## Source-code sale handoff

See the [Arabic delivery index](docs/commercial/README_AR.md), [signing and buyer setup](docs/commercial/SIGNING_AR.md), [sale scope and rights disclosures](docs/commercial/SALE_SCOPE_AR.md), and [acceptance checklist](docs/commercial/ACCEPTANCE_AR.md). Release builds now require a private release key; there is no debug-signing fallback. The source archive grants no rights by itself and excludes production keys and customer data.
