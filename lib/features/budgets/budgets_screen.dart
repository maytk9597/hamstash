import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/database.dart';
import '../../providers.dart';

class _BudgetInfo {
  const _BudgetInfo(this.category, this.limit, this.spent);
  final TxCategory category;
  final int limit;
  final int spent;

  double get used => spent / limit;
  bool get over => used >= 1;
  bool get warn => used >= 0.8 && !over;
}

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final budgets = ref.watch(budgetsProvider).value ?? const {};
    final items = ref.watch(monthTransactionsProvider).value ?? const [];

    final spent = <int, int>{};
    for (final i in items.where((i) => i.tx.type == TxType.expense)) {
      spent[i.category.id] = (spent[i.category.id] ?? 0) + i.tx.amount;
    }
    final expenseCats = categories.where((c) => c.type == TxType.expense);
    final infos = [
      for (final c in expenseCats)
        if ((budgets[c.id] ?? 0) > 0) _BudgetInfo(c, budgets[c.id]!, spent[c.id] ?? 0),
    ];
    final unbudgeted = expenseCats.where((c) => !budgets.containsKey(c.id)).toList();

    void edit(TxCategory c) => _openBudgetSheet(context, ref, c, budgets[c.id]);

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const PageHeader('Budgets', trailing: MonthSwitcher(compact: true)),
        ?_alert(infos),
        if (infos.isEmpty)
          HsCard(
            radius: 24,
            margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            padding: const EdgeInsets.all(18),
            child: Text(
              "No budgets yet. Pick a category below and I'll keep an eye on it.",
              style: nunito(14, weight: FontWeight.w600, color: Hs.brown, height: 1.4),
            ),
          )
        else ...[
          _TotalCard(infos: infos),
          HsCard(
            radius: 24,
            margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: DividedColumn(children: [
              for (final b in infos) _BudgetRow(info: b, onTap: () => edit(b.category)),
            ]),
          ),
        ],
        if (unbudgeted.isNotEmpty) ...[
          const SectionLabel('No budget yet', padding: EdgeInsets.fromLTRB(22, 20, 22, 8)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final c in unbudgeted) _AddChip(name: c.name, onTap: () => edit(c))],
            ),
          ),
        ],
      ],
    );
  }

  /// Peanut's banner when any budget is over, or at 80% or more.
  Widget? _alert(List<_BudgetInfo> infos) {
    final overs = infos.where((b) => b.over).toList();
    final warns = infos.where((b) => b.warn).toList();
    if (overs.isEmpty && warns.isEmpty) return null;

    final String title, body;
    if (overs.isNotEmpty) {
      final by = overs.fold<int>(0, (s, b) => s + b.spent - b.limit);
      title = 'Whoa, slow down!';
      body = '${overs.map((b) => b.category.name).join(' & ')} ${overs.length > 1 ? 'are' : 'is'} over budget by ${formatMoney(by)}.'
          '${warns.isNotEmpty ? ' ${warns.first.category.name} is at ${(warns.first.used * 100).round()}%.' : ''}';
    } else {
      title = 'Squeak! Heads up';
      body = '${warns.first.category.name} is at ${(warns.first.used * 100).round()}% of its budget.';
    }

    return PopCard(
      color: overs.isNotEmpty ? Hs.pinkLight : Hs.yellowLight,
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      padding: const EdgeInsets.fromLTRB(6, 10, 14, 10),
      child: Row(
        children: [
          SvgPicture.asset(overs.isNotEmpty ? peanutOverAsset : peanutAsset, width: 84, height: 84),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: fredoka(19)),
                const SizedBox(height: 3),
                Text(body, style: nunito(14, weight: FontWeight.w600, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({required this.infos});
  final List<_BudgetInfo> infos;

  @override
  Widget build(BuildContext context) {
    final budget = infos.fold<int>(0, (s, b) => s + b.limit);
    final spent = infos.fold<int>(0, (s, b) => s + b.spent);
    final used = spent / budget;

    return HsCard(
      radius: 24,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(child: Text('Spent of budgeted', style: nunito(14, weight: FontWeight.w800, color: Hs.brown))),
              Text.rich(
                TextSpan(children: [
                  TextSpan(text: formatMoney(spent), style: fredoka(20, color: Hs.ink)),
                  TextSpan(text: ' / ${formatMoney(budget)}'),
                ]),
                style: nunito(14, color: Hs.muted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ProgressTrack(fraction: used, color: budgetBarColor(used), height: 14),
        ],
      ),
    );
  }
}

class _BudgetRow extends StatelessWidget {
  const _BudgetRow({required this.info, required this.onTap});
  final _BudgetInfo info;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = info;
    final String status;
    final Color statusColor;
    if (b.over) {
      status = 'Over by ${formatMoney(b.spent - b.limit)}';
      statusColor = Hs.red;
    } else if (b.warn) {
      status = '${(b.used * 100).round()}% used · ${formatMoney(b.limit - b.spent)} left';
      statusColor = Hs.warnText;
    } else {
      status = '${formatMoney(b.limit - b.spent)} left';
      statusColor = Hs.green;
    }

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            CategoryBadge.of(b.category),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(b.category.name, style: nunito(15, weight: FontWeight.w800))),
                      Text(
                        '${formatMoney(b.spent)} / ${formatMoney(b.limit)}',
                        style: nunito(13, weight: FontWeight.w800, color: Hs.muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ProgressTrack(fraction: b.used, color: budgetBarColor(b.used)),
                  const SizedBox(height: 6),
                  Text(status, style: nunito(12.5, weight: FontWeight.w800, color: statusColor)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddChip extends StatelessWidget {
  const _AddChip({required this.name, required this.onTap});
  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => DashedBorder(
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            hoverColor: Hs.yellowLight,
            customBorder: const StadiumBorder(),
            child: Container(
              height: 40,
              padding: const EdgeInsets.fromLTRB(10, 0, 14, 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Symbols.add_rounded, size: 18, color: Hs.brown),
                  const SizedBox(width: 4),
                  Text(name, style: nunito(14, weight: FontWeight.w800, color: Hs.brown)),
                ],
              ),
            ),
          ),
        ),
      );
}

Future<void> _openBudgetSheet(BuildContext context, WidgetRef ref, TxCategory category, int? current) async {
  final message = await showHsSheet<String>(
    context,
    (_) => _BudgetSheet(category: category, current: current),
  );
  if (message != null && context.mounted) showHsToast(context, message);
}

/// Set, change or remove one category's monthly limit.
/// Pops with a toast message, or nothing.
class _BudgetSheet extends ConsumerStatefulWidget {
  const _BudgetSheet({required this.category, required this.current});
  final TxCategory category;
  final int? current;

  @override
  ConsumerState<_BudgetSheet> createState() => _BudgetSheetState();
}

class _BudgetSheetState extends ConsumerState<_BudgetSheet> {
  late final _ctrl = TextEditingController(text: widget.current?.toString() ?? '');

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final limit = int.tryParse(_ctrl.text) ?? 0;
    if (limit <= 0) return;
    await ref.read(repositoryProvider).setBudget(widget.category.id, limit);
    if (mounted) Navigator.pop(context, '${widget.category.name} budget set to ${formatMoney(limit)}');
  }

  Future<void> _remove() async {
    await ref.read(repositoryProvider).removeBudget(widget.category.id);
    if (mounted) Navigator.pop(context, '${widget.category.name} budget removed');
  }

  @override
  Widget build(BuildContext context) {
    final big = fredoka(30);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          CategoryBadge.of(widget.category, size: 44),
          const SizedBox(width: 12),
          Expanded(child: Text('${widget.category.name} budget', style: fredoka(22))),
        ]),
        const SizedBox(height: 14),
        FieldBox(
          label: 'Monthly limit',
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: Row(children: [
            Text('¥', style: fredoka(26, color: Hs.muted)),
            const SizedBox(width: 6),
            Expanded(
              child: TextField(
                controller: _ctrl,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(9)],
                style: big,
                decoration: InputDecoration.collapsed(hintText: '0', hintStyle: big.copyWith(color: Hs.faint)),
                onSubmitted: (_) => _save(),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text('Peanut warns you at 80% and again at 100%.', style: nunito(13, color: Hs.muted)),
        ),
        const SizedBox(height: 14),
        PrimaryButton(label: 'Save budget', height: 54, fontSize: 18, radius: 18, onPressed: _save),
        if (widget.current != null) ...[
          const SizedBox(height: 8),
          HsTextButton(label: 'Remove budget', color: Hs.red, onPressed: _remove),
        ],
      ],
    );
  }
}
