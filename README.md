# Bar Inventory (Flutter, offline, SQLite)

Phase 1 foundation: SQLite schema, one stock ledger, all business rules, PIN, English + Burmese, theme and navigation shell.

## First run (on a PC with Flutter installed)
    flutter create . --platforms=android,windows   # adds the android/ and windows/ folders, keeps lib/
    flutter pub get
    flutter gen-l10n
    flutter test                                   # ledger + rule tests
    flutter run                                    # tablet / emulator
    flutter build apk --release                    # build/app/outputs/flutter-apk/app-release.apk

## Layout
    lib/core/db/schema.dart            tables (one stock_ledger instead of many subqueries)
    lib/core/ledger/ledger.dart        ALL stock maths: stock, day figures, closed days, reversals
    lib/core/services/inventory_service.dart   record sale / purchase / transfer / FOC / adjustment, void, daily count
    lib/core/services/pin_service.dart         device PIN (replaces admin/staff logins)
    lib/l10n/                          app_en.arb, app_my.arb, rule_messages.dart
    lib/ui/                            theme from the mockups, rail/bottom-nav shell
    test/inventory_service_test.dart   the business rules as tests

## Rule: screens never touch the database. They call InventoryService and show RuleException messages via ruleMessage().
