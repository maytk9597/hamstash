# Expense Tracker (Flutter)

Expense and income tracker for iOS and Android. Data is stored locally with
SQLite (drift). Excel import/export will be added next.

## Setup

The `lib/` code is written by hand, so you need to generate the platform
folders and the database code once:

```bash
cd expense_tracker

# 1. Generate ios/ and android/ (existing files are not overwritten).
#    Change the org to your own reverse domain; it becomes the bundle ID.
flutter create --org com.yourcompany --platforms=ios,android .

# 2. Install packages (pulls the latest compatible versions).
flutter pub get

# 3. Generate the drift code (lib/data/database.g.dart).
#    Run again whenever you change lib/data/database.dart.
dart run build_runner build --delete-conflicting-outputs

# 4. Run tests and the app.
flutter test
flutter run
```

If `flutter pub get` reports a version conflict, run
`flutter pub upgrade --major-versions`.

## Structure

```
lib/
  main.dart                 ProviderScope + app entry
  app.dart                  Theme (light/dark) + bottom navigation
  providers.dart            Riverpod providers (db, repository, month, summary)
  core/
    category_icons.dart     Icon keys, color palette, payment methods
    formatters.dart         Money (¥) and date formatting
  data/
    database.dart           drift tables: Categories, Transactions, Budgets
    expense_repository.dart All DB reads/writes (UI never calls drift directly)
  features/
    home/                   Month switcher, summary card, transaction list
    transactions/           Add / edit / delete form
    categories/             Expense/income tabs, add + archive
    settings/               Placeholders for Excel import/export
test/
  repository_test.dart      In-memory DB tests for the repository
```

## Design notes

- **Amounts are integers** in the smallest currency unit (yen), so there are no
  floating-point rounding errors.
- **Categories are archived, not deleted**, so old transactions keep their category.
- **Icons are stored as string keys**, not code points, so release builds can
  tree-shake icon fonts.
- **Budgets table** already exists for the budget feature later.

## Roadmap

1. ~~Data model, add/edit/list, categories~~ (done)
2. Excel/CSV export (`excel`, `share_plus`, `path_provider`)
3. Excel/CSV import with preview and validation (`file_picker`)
4. Reports tab with charts (`fl_chart`)
5. Budgets with 80% / 100% warnings
6. Settings: currency, language (ja/en), theme
7. Store prep: privacy policy, icons, App Privacy / Data safety forms
