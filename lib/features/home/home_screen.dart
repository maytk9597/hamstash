import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/database.dart';
import '../../data/expense_repository.dart';
import '../../providers.dart';
import '../transactions/transaction_form_screen.dart';

final _dayLabel = DateFormat('MM/dd EEE');

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txs = ref.watch(monthTransactionsProvider);

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.only(bottom: 100),
          children: [
            const MonthSwitcher(),
            const _StashCard(),
            ...txs.when(
              loading: () => const [Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))],
              error: (e, _) => [Padding(padding: const EdgeInsets.all(32), child: Text('Error: $e'))],
              data: (items) => items.isEmpty
                  ? const [
                      EmptyState(
                        title: 'No transactions this month',
                        message: "My cheeks are empty! Tap Add and I'll start stashing.",
                      ),
                    ]
                  : [for (final day in _groupByDay(items)) _DayGroup(items: day)],
            ),
          ],
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: PrimaryButton(
            icon: Symbols.add_rounded,
            label: 'Add',
            fontSize: 18,
            floating: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 22, 0),
            onPressed: () => openTransactionForm(context, ref),
          ),
        ),
      ],
    );
  }

  /// [items] are already sorted newest first, so same-day rows are adjacent.
  static List<List<TxWithCategory>> _groupByDay(List<TxWithCategory> items) {
    final groups = <List<TxWithCategory>>[];
    for (final item in items) {
      if (groups.isEmpty || !DateUtils.isSameDay(groups.last.first.tx.date, item.tx.date)) {
        groups.add([]);
      }
      groups.last.add(item);
    }
    return groups;
  }
}

class _StashCard extends ConsumerWidget {
  const _StashCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(monthSummaryProvider).value ?? const MonthSummary(income: 0, expense: 0);
    final positive = s.balance >= 0;

    return PopCard(
      color: Hs.yellow,
      radius: 26,
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  positive ? 'Stashed this month' : 'Spent more than earned',
                  style: nunito(13, weight: FontWeight.w800, color: Hs.brown),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${positive ? '' : '-'}${formatMoney(s.balance.abs())}',
                    style: fredoka(40, height: 1.15),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _MiniStat(Symbols.south_west_rounded, 'Income', '+${formatMoney(s.income)}', Hs.green)),
              const SizedBox(width: 8),
              Expanded(child: _MiniStat(Symbols.north_east_rounded, 'Expense', '-${formatMoney(s.expense)}', Hs.red)),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.icon, this.label, this.value, this.color);
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(color: Hs.cream, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 4),
              Text(label, style: nunito(12, weight: FontWeight.w800, color: Hs.brown)),
            ]),
            const SizedBox(height: 1),
            FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: fredoka(18, color: color))),
          ],
        ),
      );
}

class _DayGroup extends ConsumerWidget {
  const _DayGroup({required this.items});
  final List<TxWithCategory> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final net = items.fold<int>(0, (sum, i) => sum + (i.tx.type == TxType.income ? i.tx.amount : -i.tx.amount));
    final header = nunito(13, weight: FontWeight.w800, color: Hs.muted);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_dayLabel.format(items.first.tx.date), style: header),
              Text('${net >= 0 ? '+' : '-'}${formatMoney(net.abs())}', style: header),
            ],
          ),
        ),
        HsCard(
          child: DividedColumn(children: [
            for (final item in items)
              _TransactionRow(
                item: item,
                onTap: () => openTransactionForm(context, ref, existing: item.tx),
              ),
          ]),
        ),
      ],
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.item, required this.onTap});
  final TxWithCategory item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tx = item.tx;
    final isIncome = tx.type == TxType.income;
    final sub = [tx.note, tx.paymentMethod].where((s) => s.isNotEmpty).join('  ·  ');

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            CategoryBadge.of(item.category),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.category.name, style: nunito(15, weight: FontWeight.w800)),
                  Text(
                    sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: nunito(13, weight: FontWeight.w600, color: Hs.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${isIncome ? '+' : '-'}${formatMoney(tx.amount)}',
              style: fredoka(16, color: isIncome ? Hs.green : Hs.red),
            ),
          ],
        ),
      ),
    );
  }
}
