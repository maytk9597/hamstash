import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/database.dart';
import 'data/expense_repository.dart';

/// Loaded before runApp and injected with an override in main.dart.
final prefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('prefsProvider must be overridden'),
);

const onboardedKey = 'onboarded';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final repositoryProvider = Provider<ExpenseRepository>(
  (ref) => ExpenseRepository(ref.watch(databaseProvider)),
);

enum AppTab { home, reports, budgets, categories, settings }

/// The bottom-navigation tab. A provider so other screens can switch tabs
/// (e.g. Peanut's "See budgets" button).
class CurrentTab extends Notifier<AppTab> {
  @override
  AppTab build() => AppTab.home;

  void go(AppTab tab) => state = tab;
}

final currentTabProvider = NotifierProvider<CurrentTab, AppTab>(CurrentTab.new);

/// The month shown on Home, Reports and Budgets (always the 1st of the month).
class SelectedMonth extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  void previous() => state = DateTime(state.year, state.month - 1);
  void next() => state = DateTime(state.year, state.month + 1);

  /// Jump to the month containing [date].
  void show(DateTime date) => state = DateTime(date.year, date.month);
}

final selectedMonthProvider =
    NotifierProvider<SelectedMonth, DateTime>(SelectedMonth.new);

final monthTransactionsProvider = StreamProvider<List<TxWithCategory>>((ref) {
  final month = ref.watch(selectedMonthProvider);
  return ref.watch(repositoryProvider).watchMonth(month);
});

final categoriesProvider = StreamProvider<List<TxCategory>>(
  (ref) => ref.watch(repositoryProvider).watchCategories(),
);

/// Monthly limit per category id.
final budgetsProvider = StreamProvider<Map<int, int>>(
  (ref) => ref.watch(repositoryProvider).watchBudgets().map(
        (rows) => {for (final b in rows) b.categoryId: b.monthlyLimit},
      ),
);

class MonthSummary {
  const MonthSummary({required this.income, required this.expense});
  final int income;
  final int expense;
  int get balance => income - expense;
}

MonthSummary summarize(Iterable<TxEntry> txs) {
  var income = 0, expense = 0;
  for (final tx in txs) {
    if (tx.type == TxType.income) {
      income += tx.amount;
    } else {
      expense += tx.amount;
    }
  }
  return MonthSummary(income: income, expense: expense);
}

final monthSummaryProvider = Provider<AsyncValue<MonthSummary>>((ref) {
  return ref
      .watch(monthTransactionsProvider)
      .whenData((items) => summarize(items.map((i) => i.tx)));
});

class MonthTotals {
  const MonthTotals(this.month, this.summary);
  final DateTime month;
  final MonthSummary summary;
}

/// Income and expense for the selected month and the five before it, oldest first.
final sixMonthTotalsProvider = StreamProvider<List<MonthTotals>>((ref) {
  final selected = ref.watch(selectedMonthProvider);
  final months = [
    for (var i = 5; i >= 0; i--) DateTime(selected.year, selected.month - i),
  ];
  final end = DateTime(selected.year, selected.month + 1);

  return ref.watch(repositoryProvider).watchRange(months.first, end).map((items) => [
        for (final m in months)
          MonthTotals(
            m,
            summarize(items
                .map((i) => i.tx)
                .where((tx) => tx.date.year == m.year && tx.date.month == m.month)),
          ),
      ]);
});
