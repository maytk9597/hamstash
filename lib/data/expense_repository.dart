import 'package:drift/drift.dart';

import 'database.dart';

/// A transaction joined with its category, for display.
class TxWithCategory {
  const TxWithCategory(this.tx, this.category);
  final TxEntry tx;
  final TxCategory category;
}

/// All database reads and writes go through here, so the UI never touches
/// drift directly. Excel import/export will also use this class.
class ExpenseRepository {
  ExpenseRepository(this._db);
  final AppDatabase _db;

  // ---------- Transactions ----------

  /// Transactions in [start, end), newest first.
  Stream<List<TxWithCategory>> watchRange(DateTime start, DateTime end) {
    final t = _db.transactions;
    final c = _db.categories;
    final query = _db.select(t).join([
      innerJoin(c, c.id.equalsExp(t.categoryId)),
    ])
      ..where(t.date.isBiggerOrEqualValue(start) & t.date.isSmallerThanValue(end))
      ..orderBy([OrderingTerm.desc(t.date), OrderingTerm.desc(t.id)]);

    return query.watch().map((rows) => [
          for (final row in rows)
            TxWithCategory(row.readTable(t), row.readTable(c)),
        ]);
  }

  /// All transactions in the calendar month containing [month].
  Stream<List<TxWithCategory>> watchMonth(DateTime month) {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    return watchRange(start, end);
  }

  Future<int> addTransaction({
    required TxType type,
    required int amount,
    required DateTime date,
    required int categoryId,
    String note = '',
    String paymentMethod = 'cash',
  }) {
    return _db.into(_db.transactions).insert(
          TransactionsCompanion.insert(
            type: type,
            amount: amount,
            date: date,
            categoryId: categoryId,
            note: Value(note),
            paymentMethod: Value(paymentMethod),
          ),
        );
  }

  Future<void> updateTransaction({
    required int id,
    required TxType type,
    required int amount,
    required DateTime date,
    required int categoryId,
    required String note,
    required String paymentMethod,
  }) async {
    await (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(
      TransactionsCompanion(
        type: Value(type),
        amount: Value(amount),
        date: Value(date),
        categoryId: Value(categoryId),
        note: Value(note),
        paymentMethod: Value(paymentMethod),
      ),
    );
  }

  Future<void> deleteTransaction(int id) async {
    await (_db.delete(_db.transactions)..where((t) => t.id.equals(id))).go();
  }

  // ---------- Categories ----------

  Stream<List<TxCategory>> watchCategories() {
    return (_db.select(_db.categories)
          ..where((c) => c.isArchived.equals(false))
          ..orderBy([(c) => OrderingTerm.asc(c.id)]))
        .watch();
  }

  Future<int> addCategory({
    required String name,
    required TxType type,
    required int color,
    required String iconKey,
  }) {
    return _db.into(_db.categories).insert(
          CategoriesCompanion.insert(
            name: name,
            type: type,
            color: color,
            iconKey: iconKey,
          ),
        );
  }

  Future<void> archiveCategory(int id) => _setArchived(id, true);

  /// Undo for [archiveCategory].
  Future<void> restoreCategory(int id) => _setArchived(id, false);

  Future<void> _setArchived(int id, bool archived) async {
    await (_db.update(_db.categories)..where((c) => c.id.equals(id)))
        .write(CategoriesCompanion(isArchived: Value(archived)));
  }

  // ---------- Budgets ----------

  Stream<List<Budget>> watchBudgets() => _db.select(_db.budgets).watch();

  Future<int?> budgetFor(int categoryId) async {
    final row = await (_db.select(_db.budgets)
          ..where((b) => b.categoryId.equals(categoryId)))
        .getSingleOrNull();
    return row?.monthlyLimit;
  }

  /// Creates the budget, or replaces the limit if one already exists.
  Future<void> setBudget(int categoryId, int monthlyLimit) async {
    await _db.into(_db.budgets).insert(
          BudgetsCompanion.insert(categoryId: categoryId, monthlyLimit: monthlyLimit),
          onConflict: DoUpdate(
            (_) => BudgetsCompanion(monthlyLimit: Value(monthlyLimit)),
            target: [_db.budgets.categoryId],
          ),
        );
  }

  Future<void> removeBudget(int categoryId) async {
    await (_db.delete(_db.budgets)..where((b) => b.categoryId.equals(categoryId))).go();
  }

  /// Total expense in [categoryId] for the month containing [month].
  /// [excludeId] leaves out one transaction (the one being edited).
  Future<int> spentInMonth(int categoryId, DateTime month, {int? excludeId}) async {
    final t = _db.transactions;
    final total = t.amount.sum();
    var where = t.categoryId.equals(categoryId) &
        t.type.equalsValue(TxType.expense) &
        t.date.isBiggerOrEqualValue(DateTime(month.year, month.month)) &
        t.date.isSmallerThanValue(DateTime(month.year, month.month + 1));
    if (excludeId != null) where = where & t.id.isNotValue(excludeId);

    final query = _db.selectOnly(t)
      ..addColumns([total])
      ..where(where);
    return (await query.getSingle()).read(total) ?? 0;
  }
}
