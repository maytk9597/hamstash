import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

/// Stored as an int in the database (0 = expense, 1 = income).
/// Only append new values at the end, never reorder.
enum TxType { expense, income }

@DataClassName('TxCategory')
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 50)();
  IntColumn get type => intEnum<TxType>()();

  /// ARGB color value, e.g. 0xFFE57373.
  IntColumn get color => integer()();

  /// Key into [categoryIcons] (lib/core/category_icons.dart).
  TextColumn get iconKey => text()();

  /// Archived instead of deleted, so old transactions keep their category.
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
}

@DataClassName('TxEntry')
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get type => intEnum<TxType>()();

  /// Amount in the smallest currency unit (yen = 1, so 1200 means ¥1,200).
  /// Integers avoid floating-point rounding errors.
  IntColumn get amount => integer()();
  DateTimeColumn get date => dateTime()();
  IntColumn get categoryId => integer().references(Categories, #id)();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get paymentMethod => text().withDefault(const Constant('cash'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('Budget')
class Budgets extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get categoryId => integer().references(Categories, #id).unique()();
  IntColumn get monthlyLimit => integer()();
}

@DriftDatabase(tables: [Categories, Transactions, Budgets])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'expense_tracker'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _seedDefaultCategories();
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  Future<void> _seedDefaultCategories() async {
    const defaults = [
      ('Food', TxType.expense, 0xFFE57373, 'food'),
      ('Transport', TxType.expense, 0xFF64B5F6, 'transport'),
      ('Shopping', TxType.expense, 0xFFBA68C8, 'shopping'),
      ('Bills', TxType.expense, 0xFFFFB74D, 'bills'),
      ('Housing', TxType.expense, 0xFF4DB6AC, 'home'),
      ('Health', TxType.expense, 0xFFF06292, 'health'),
      ('Entertainment', TxType.expense, 0xFF9575CD, 'entertainment'),
      ('Other', TxType.expense, 0xFF90A4AE, 'other'),
      ('Salary', TxType.income, 0xFF81C784, 'salary'),
      ('Bonus', TxType.income, 0xFFAED581, 'gift'),
      ('Other income', TxType.income, 0xFF4DD0E1, 'other'),
    ];
    await batch((b) {
      b.insertAll(categories, [
        for (final (name, type, color, icon) in defaults)
          CategoriesCompanion.insert(
            name: name,
            type: type,
            color: color,
            iconKey: icon,
          ),
      ]);
    });
  }
}
