# Flow Till — Offline POS & Inventory

**Sell, stock, and report — even without internet.**

Flow Till is a complete Flutter point-of-sale (POS) and inventory app for small shops, kiosks, and market stalls. It runs 100% offline with a local SQLite database, so you never lose a sale when the network goes down.

Built for international buyers: English-only UI, USD default currency (fully configurable), white-label ready, and packaged for Gumroad delivery.

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B) ![Offline-first](https://img.shields.io/badge/Offline-first-SQLite-16A36A) ![License](https://img.shields.io/badge/License-MIT-blue)

---

## What you get

- **Fast checkout** — searchable catalog, category filters, best-seller shortcuts, and barcode scanning (`mobile_scanner`). One-tap add with live stock checks.
- **Atomic sales** — bill creation and stock deduction happen in one SQLite transaction. No overselling, no partial sales.
- **Discounts & tax** — fixed or percentage discounts, configurable VAT/tax rate, Cash / Card / Bank transfer / Wallet payments.
- **Inventory** — products with barcode, cost price, category, and stock quantity. Search by name, barcode, or category. Low-stock and out-of-stock filters.
- **Dashboard** — today's revenue, receipt count, estimated profit, low-stock and out-of-stock alerts, best sellers from real sales data.
- **Receipts** — PDF receipts in 58 mm, 80 mm, and A4 via the system print dialog. Full sales history with search and reprints.
- **Backup & restore** — JSON export/import via clipboard. Demo data loader and confirmed store reset.
- **Themes** — light, dark, and system mode. Material 3 design, phone and tablet layouts.

## Screenshots

> Add your screenshots here before publishing on Gumroad. Suggested shots:
> 1. Overview dashboard (today's revenue + stock alerts)
> 2. Sell screen with catalog and cart
> 3. Barcode scanner
> 4. Inventory list with stock badges
> 5. Receipt history and PDF preview
> 6. Settings (theme + paper size)

## Tech stack

- Flutter / Dart
- Riverpod 2 (state management)
- SQLite via `sqflite` (local, offline source of truth)
- `mobile_scanner` (barcode scanning)
- `pdf` + `printing` (receipt generation)
- `intl` + `uuid`

## Architecture

```
lib/
  core/
    config/       White-label defaults (AppConfig)
    database/     SQLite schema, migrations, repositories, backup
    l10n/         English strings
    providers/    App-wide providers (theme, paper size, navigation)
    theme/        Material 3 themes
    utils/        Number input helpers
  features/
    dashboard/    Daily sales analytics
    inventory/    Product management and stock filters
    billing/      Scanner, catalog, cart, and checkout
    bills/        Sales history and receipt details
    settings/     Theme, backup, restore, store maintenance
  models/         Product, Bill, BillItem
  shared/
    services/     PDF receipt generation
    widgets/      Shared UI components
```

UI reads and mutates data through Riverpod providers. SQLite remains the source of truth. The database file is `pos_app.db`; migrations preserve existing data.

## Run locally

Requirements:
- Flutter SDK compatible with the Dart constraint in `pubspec.yaml`
- Android Studio / Xcode or another supported Flutter toolchain
- Android device or emulator for camera scanning

```bash
git clone https://github.com/l06i/flow-till.git
cd flow-till
flutter pub get
flutter analyze
flutter test
flutter run
```

Build a debug APK:

```bash
flutter build apk --debug
```

## White-label customization

Edit `lib/core/config/app_config.dart`:

- `appName` — product display title (default: `Flow Till`)
- `businessName` — receipt business heading (default: `Your Store`)
- `currencyCode` and `currencySymbol` — currency display (default: `USD` / `$`)
- `taxPercent` — default tax percentage (0 disables tax)
- `lowStockThreshold` — inventory warning threshold
- `receiptHeader` and `receiptFooter` — receipt notes
- `primaryColor`, `secondaryColor`, `surfaceColor` — brand palette

For Android store branding, update `android/app/src/main/AndroidManifest.xml` (app label) and replace launcher icons in `android/app/src/main/res/mipmap-*`. **Before publishing a buyer-specific build, choose a unique Android `applicationId`** in `android/app/build.gradle.kts` (default: `com.flowtill.pos`) and configure your own signing key. Do not reuse the debug signing key for production.

See [docs/REBRANDING.md](docs/REBRANDING.md) for the full checklist.

## Database and backup

The database filename remains `pos_app.db` so existing installations upgrade in place.

Settings exports a portable JSON backup to the clipboard and restores from pasted JSON. Store reset permanently deletes local products and bills; export a backup first. Sample data is clearly labeled and can be deleted from inventory.

## Limitations

- English-only UI. Product names and custom categories are user data and are not translated.
- PDF receipts support 58 mm, 80 mm, and A4 through the saved preference. Printing uses the platform system preview/print dialog; no Bluetooth/USB ESC/POS integration is included.
- JSON backup is clipboard-based, not a file-picker workflow. Protect exported backups because they contain business and sales data.
- Single-device offline database. No cloud sync, user authentication, multi-branch support, or role-based access control.
- Estimated profit uses the cost price saved on each sold line. Products with cost price 0 will show gross profit equal to the selling price; update costs for meaningful profit reporting.
- Validate on a physical Android device before delivery: camera permissions, barcode scanning, stock conflicts, and printer output.

## Gumroad delivery

This repository is packaged for Gumroad sale as a Flutter source-code product. See [docs/GUMROAD_LISTING.md](docs/GUMROAD_LISTING.md) for the listing title, description, tags, pricing guidance, and delivery checklist.

## Production checklist

1. Set the buyer's brand, currency, tax, and stock threshold in `AppConfig`.
2. Replace launcher assets and Android `applicationId`.
3. Verify tax rules and receipt wording for the buyer's jurisdiction.
4. Test camera permissions, barcode scanning, stock conflicts, and printer output on physical devices.
5. Test backup and restore with a copy of real data.
6. Configure release signing and privacy disclosures.
7. Run analysis, tests, and a signed release build.

## License

MIT — see [LICENSE](LICENSE). You may use, copy, modify, and resell the source under the terms of the MIT License. Each buyer is responsible for their own store branding, tax compliance, and app-store policies.
