# Gumroad Listing — Flow Till

Copy-paste ready listing for Gumroad. Replace bracketed items before publishing.

## Title

Flow Till — Offline POS & Inventory App (Flutter Source Code)

## Subtitle / short description

Sell, stock, and report without internet. Complete Flutter POS for small shops.

## Description (HTML-ready)

**Flow Till is a complete offline point-of-sale and inventory app for small shops, kiosks, and market stalls.**

No internet needed to sell. Your data lives on the device in SQLite, so the till keeps working when the network goes down.

### What's included

- Fast checkout with searchable catalog, category filters, and best-seller shortcuts
- Barcode scanning with camera (`mobile_scanner`)
- Atomic checkout: bill + stock deduction in one transaction — no overselling
- Fixed/percentage discounts, configurable tax, Cash / Card / Bank transfer / Wallet
- Inventory with barcode, cost price, category, low-stock and out-of-stock alerts
- Dashboard: today's revenue, receipts, estimated profit, best sellers
- PDF receipts (58 mm / 80 mm / A4) with full sales history and reprints
- JSON backup & restore, demo data, confirmed store reset
- Light / dark / system themes, Material 3, phone + tablet layouts
- English-only UI, USD default currency (fully configurable in one file)
- White-label ready: change store name, currency, tax, and colors in `AppConfig`

### Tech stack

Flutter / Dart, Riverpod 2, SQLite (`sqflite`), `mobile_scanner`, `pdf` + `printing`, `intl`, `uuid`.

### You get

- Full Flutter source code (this repository)
- README with setup, white-label, and production checklist
- Rebranding guide (`docs/REBRANDING.md`)
- MIT License

### Requirements

- Flutter SDK (see `pubspec.yaml` for Dart constraint)
- Android Studio / Xcode for builds
- Physical Android device recommended for barcode/printer testing

### Limitations (please read)

- Single-device offline database — no cloud sync, accounts, or multi-branch
- Printing uses the system print dialog — no Bluetooth/USB ESC/POS driver included
- Backup is clipboard-based JSON, not a file picker
- You are responsible for your store's tax rules, receipt wording, signing keys, and app-store policies

### Support

[Add your support email / Gumroad message link here.]

---

## Tags / keywords

flutter, pos, point of sale, inventory, offline pos, barcode scanner, billing app, retail, small business, sqlite, riverpod, receipt pdf, gumroad, source code, android pos

## Suggested pricing

- Starter: $49 — source code only
- Standard: $79 — source + rebranding guide + 30 days support
- Extended: $149 — source + 1:1 setup call + 90 days support

Adjust to your audience. The $49–$79 range converts well for Flutter POS templates.

## Cover image checklist

- [ ] Hero screenshot: Overview dashboard
- [ ] Sell screen with catalog + cart
- [ ] Barcode scanner in action
- [ ] Inventory with stock badges
- [ ] Receipt PDF preview (80 mm)
- [ ] Settings (theme + paper size)
- [ ] Feature grid graphic (offline, barcode, PDF, backup)

## Delivery checklist (before you hit Publish)

- [ ] `flutter pub get && flutter analyze && flutter test` pass on your machine
- [ ] `flutter build apk --debug` succeeds
- [ ] Tested on a physical Android device (scan, sell, print preview, backup/restore)
- [ ] Screenshots added to this repo's `docs/screenshots/` or Gumroad gallery
- [ ] Zip the repo (exclude `build/`, `.dart_tool/`, `android/.gradle/`) and upload to Gumroad
- [ ] Set license to MIT, add support email, set refund policy
- [ ] Publish, then buy/test the download link yourself
