import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/database.dart';
import '../../providers.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(monthTransactionsProvider).value ?? const [];

    // Expense per category, largest first.
    final totals = <int, ({TxCategory category, int amount})>{};
    for (final i in items.where((i) => i.tx.type == TxType.expense)) {
      final prev = totals[i.category.id]?.amount ?? 0;
      totals[i.category.id] = (category: i.category, amount: prev + i.tx.amount);
    }
    final slices = totals.values.toList()..sort((a, b) => b.amount.compareTo(a.amount));

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const PageHeader('Reports', trailing: MonthSwitcher(compact: true)),
        if (slices.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 20),
            child: EmptyState(
              title: 'Nothing to chart yet',
              message: "Log a few expenses and I'll draw you a pie. Hamsters love pie.",
            ),
          )
        else
          _WhereItWent(slices: slices),
        const _LastSixMonths(),
      ],
    );
  }
}

class _WhereItWent extends StatelessWidget {
  const _WhereItWent({required this.slices});
  final List<({TxCategory category, int amount})> slices;

  @override
  Widget build(BuildContext context) {
    final total = slices.fold<int>(0, (s, e) => s + e.amount);
    final largest = slices.first.amount;

    return HsCard(
      radius: 24,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Where it went', style: nunito(16, weight: FontWeight.w800)),
          const SizedBox(height: 16),
          Center(
            child: SizedBox.square(
              dimension: 168,
              child: CustomPaint(
                painter: _DonutPainter([
                  for (final s in slices) (s.amount / total, Color(s.category.color)),
                ]),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Spent', style: nunito(12, weight: FontWeight.w800, color: Hs.muted)),
                      const SizedBox(height: 2),
                      Text(formatMoney(total), style: fredoka(19)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          for (final (i, s) in slices.indexed) ...[
            if (i > 0) const SizedBox(height: 12),
            Row(
              children: [
                CategoryBadge.of(s.category, size: 36, iconSize: 19),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text.rich(
                              TextSpan(children: [
                                TextSpan(text: s.category.name),
                                TextSpan(
                                  text: ' ${(s.amount / total * 100).round()}%',
                                  style: nunito(14, color: Hs.muted),
                                ),
                              ]),
                              overflow: TextOverflow.ellipsis,
                              style: nunito(14, weight: FontWeight.w800),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(formatMoney(s.amount), style: fredoka(14)),
                        ],
                      ),
                      const SizedBox(height: 5),
                      ProgressTrack(fraction: s.amount / largest, color: Color(s.category.color), height: 6),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Ring chart: one arc per (fraction, colour), clockwise from 12 o'clock.
class _DonutPainter extends CustomPainter {
  _DonutPainter(this.slices);
  final List<(double, Color)> slices;

  static const _thickness = 28.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(_thickness / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _thickness;
    var start = -math.pi / 2;
    for (final (fraction, color) in slices) {
      final sweep = fraction * 2 * math.pi;
      canvas.drawArc(rect, start, sweep, false, paint..color = color);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => true;
}

final _monthAbbr = DateFormat('MMM');

class _LastSixMonths extends ConsumerWidget {
  const _LastSixMonths();

  static const _barArea = 130.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final months = ref.watch(sixMonthTotalsProvider).value ?? const [];
    final peak = months.fold<int>(1, (m, t) => math.max(m, math.max(t.summary.income, t.summary.expense)));
    double h(int v) => math.max(4, v / peak * _barArea);

    Widget legend(Color c, String label) => Row(children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 5),
          Text(label, style: nunito(12, weight: FontWeight.w800, color: Hs.brown)),
        ]);

    Widget bar(double height, Color color) => Container(
          width: 13,
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6), bottom: Radius.circular(3)),
          ),
        );

    return HsCard(
      radius: 24,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text('Last 6 months', style: nunito(16, weight: FontWeight.w800))),
              legend(Hs.mint, 'Income'),
              const SizedBox(width: 12),
              legend(Hs.pink, 'Expense'),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (i, m) in months.indexed)
                Expanded(
                  child: Column(
                    children: [
                      SizedBox(
                        height: _barArea,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            bar(h(m.summary.income), Hs.mint),
                            const SizedBox(width: 3),
                            bar(h(m.summary.expense), Hs.pink),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: i == months.length - 1 ? Hs.yellow : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(_monthAbbr.format(m.month), style: nunito(12, weight: FontWeight.w800)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
