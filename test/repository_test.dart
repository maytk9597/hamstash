import 'package:drift/native.dart';
import 'package:expense_tracker/data/database.dart';
import 'package:expense_tracker/data/expense_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ExpenseRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = ExpenseRepository(db);
  });

  tearDown(() => db.close());

  test('default categories are seeded', () async {
    final cats = await repo.watchCategories().first;
    expect(cats.where((c) => c.type == TxType.expense), isNotEmpty);
    expect(cats.where((c) => c.type == TxType.income), isNotEmpty);
  });

  test('watchMonth returns only that month, newest first', () async {
    final food = (await repo.watchCategories().first).firstWhere((c) => c.name == 'Food');

    await repo.addTransaction(type: TxType.expense, amount: 500, date: DateTime(2026, 9, 30), categoryId: food.id);
    await repo.addTransaction(type: TxType.expense, amount: 1200, date: DateTime(2026, 10, 1), categoryId: food.id);
    await repo.addTransaction(type: TxType.expense, amount: 800, date: DateTime(2026, 10, 31), categoryId: food.id);
    await repo.addTransaction(type: TxType.expense, amount: 300, date: DateTime(2026, 11, 1), categoryId: food.id);

    final oct = await repo.watchMonth(DateTime(2026, 10)).first;
    expect(oct.map((e) => e.tx.amount), [800, 1200]);
    expect(oct.first.category.name, 'Food');
  });

  test('update and delete', () async {
    final food = (await repo.watchCategories().first).firstWhere((c) => c.name == 'Food');
    final id = await repo.addTransaction(type: TxType.expense, amount: 100, date: DateTime(2026, 10, 5), categoryId: food.id);

    await repo.updateTransaction(
      id: id, type: TxType.expense, amount: 250, date: DateTime(2026, 10, 5),
      categoryId: food.id, note: 'lunch', paymentMethod: 'card',
    );
    var items = await repo.watchMonth(DateTime(2026, 10)).first;
    expect(items.single.tx.amount, 250);
    expect(items.single.tx.note, 'lunch');

    await repo.deleteTransaction(id);
    items = await repo.watchMonth(DateTime(2026, 10)).first;
    expect(items, isEmpty);
  });

  test('setBudget creates, then replaces; removeBudget deletes', () async {
    final food = (await repo.watchCategories().first).firstWhere((c) => c.name == 'Food');

    expect(await repo.budgetFor(food.id), isNull);
    await repo.setBudget(food.id, 40000);
    await repo.setBudget(food.id, 30000);
    expect(await repo.budgetFor(food.id), 30000);
    expect(await repo.watchBudgets().first, hasLength(1));

    await repo.removeBudget(food.id);
    expect(await repo.budgetFor(food.id), isNull);
  });

  test('spentInMonth counts only that category, month and expenses', () async {
    final cats = await repo.watchCategories().first;
    final food = cats.firstWhere((c) => c.name == 'Food');
    final transport = cats.firstWhere((c) => c.name == 'Transport');

    final lunch = await repo.addTransaction(type: TxType.expense, amount: 1000, date: DateTime(2026, 10, 3), categoryId: food.id);
    await repo.addTransaction(type: TxType.expense, amount: 2500, date: DateTime(2026, 10, 31), categoryId: food.id);
    await repo.addTransaction(type: TxType.expense, amount: 700, date: DateTime(2026, 9, 30), categoryId: food.id);
    await repo.addTransaction(type: TxType.expense, amount: 400, date: DateTime(2026, 10, 5), categoryId: transport.id);

    expect(await repo.spentInMonth(food.id, DateTime(2026, 10)), 3500);
    expect(await repo.spentInMonth(food.id, DateTime(2026, 10), excludeId: lunch), 2500);
    expect(await repo.spentInMonth(food.id, DateTime(2026, 11)), 0);
  });

  test('archived categories are hidden and can be restored', () async {
    final food = (await repo.watchCategories().first).firstWhere((c) => c.name == 'Food');

    await repo.archiveCategory(food.id);
    expect((await repo.watchCategories().first).any((c) => c.id == food.id), isFalse);

    await repo.restoreCategory(food.id);
    expect((await repo.watchCategories().first).any((c) => c.id == food.id), isTrue);
  });
}
