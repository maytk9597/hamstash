import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/category_icons.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/database.dart';
import '../../providers.dart';

/// Peanut's warning when a save crosses 80% or 100% of a budget.
class BudgetAlert {
  const BudgetAlert({required this.over, required this.title, required this.body});
  final bool over;
  final String title;
  final String body;
}

/// What the form reports back once it closes, so the screen underneath can
/// show the toast or Peanut's warning.
class TxFeedback {
  const TxFeedback.toast(this.message, {this.peanut = false, this.month}) : alert = null;
  const TxFeedback.alert(BudgetAlert this.alert, {this.month})
      : message = '',
        peanut = false;

  final String message;
  final bool peanut;
  final BudgetAlert? alert;

  /// The month of the saved transaction, so the list jumps to it.
  final DateTime? month;
}

/// Opens the add/edit form, then shows its feedback on [context].
Future<void> openTransactionForm(BuildContext context, WidgetRef ref, {TxEntry? existing}) async {
  final feedback = await Navigator.of(context).push<TxFeedback>(
    MaterialPageRoute(builder: (_) => TransactionFormScreen(existing: existing)),
  );
  if (feedback == null || !context.mounted) return;

  if (feedback.month != null) ref.read(selectedMonthProvider.notifier).show(feedback.month!);

  final alert = feedback.alert;
  if (alert == null) {
    showHsToast(context, feedback.message, peanut: feedback.peanut);
    return;
  }
  final seeBudgets = await showPeanutModal(
    context,
    over: alert.over,
    title: alert.title,
    body: alert.body,
    primaryLabel: 'See budgets',
  );
  if (seeBudgets && context.mounted) ref.read(currentTabProvider.notifier).go(AppTab.budgets);
}

enum _Menu { none, category, payment }

/// Add a new transaction, or edit one when [existing] is given.
/// Close it through [openTransactionForm] so feedback is shown.
class TransactionFormScreen extends ConsumerStatefulWidget {
  const TransactionFormScreen({super.key, this.existing});
  final TxEntry? existing;

  @override
  ConsumerState<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;
  final _amountFocus = FocusNode();
  final _noteFocus = FocusNode();
  late TxType _type;
  late DateTime _date;
  late String _payment;
  int? _categoryId;
  _Menu _menu = _Menu.none;
  bool _amountError = false;
  bool _categoryError = false;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? TxType.expense;
    _date = e?.date ?? DateTime.now();
    _payment = e?.paymentMethod ?? paymentMethods.first;
    _categoryId = e?.categoryId;
    _amountCtrl = TextEditingController(text: e == null ? '' : '${e.amount}');
    _noteCtrl = TextEditingController(text: e?.note ?? '');
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    _amountFocus.dispose();
    _noteFocus.dispose();
    super.dispose();
  }

  void _toggleMenu(_Menu menu) {
    FocusScope.of(context).unfocus();
    setState(() => _menu = _menu == menu ? _Menu.none : menu);
  }

  void _setType(TxType type) {
    if (type == _type) return;
    setState(() {
      _type = type;
      _categoryId = null; // categories are per type
      _menu = _Menu.none;
    });
  }

  Future<void> _pickDate() async {
    setState(() => _menu = _Menu.none);
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save(List<TxCategory> options) async {
    final amount = int.tryParse(_amountCtrl.text) ?? 0;
    setState(() {
      _amountError = amount <= 0;
      _categoryError = _categoryId == null;
      _menu = _Menu.none;
    });
    if (_amountError || _categoryError) return;
    setState(() => _saving = true);

    final repo = ref.read(repositoryProvider);
    final category = options.firstWhere((c) => c.id == _categoryId);
    final day = DateTime(_date.year, _date.month, _date.day);
    final note = _noteCtrl.text.trim();

    // Check the budget before writing, so we know whether this save crosses a line.
    BudgetAlert? alert;
    if (_type == TxType.expense) {
      final limit = await repo.budgetFor(category.id);
      if (limit != null && limit > 0) {
        final before = await repo.spentInMonth(category.id, day, excludeId: widget.existing?.id);
        final after = before + amount;
        if (before < limit && after >= limit) {
          alert = BudgetAlert(
            over: true,
            title: 'Whoa, over budget!',
            body: "${category.name} is at ${formatMoney(after)} of ${formatMoney(limit)} this month. Let's take it easy for a bit!",
          );
        } else if (before < limit * 0.8 && after >= limit * 0.8) {
          alert = BudgetAlert(
            over: false,
            title: 'Squeak! ${(after / limit * 100).round()}% used',
            body: "You've used most of your ${category.name} budget. ${formatMoney(limit - after)} left until the end of the month.",
          );
        }
      }
    }

    if (_isEdit) {
      await repo.updateTransaction(
        id: widget.existing!.id,
        type: _type,
        amount: amount,
        date: day,
        categoryId: category.id,
        note: note,
        paymentMethod: _payment,
      );
    } else {
      await repo.addTransaction(
        type: _type,
        amount: amount,
        date: day,
        categoryId: category.id,
        note: note,
        paymentMethod: _payment,
      );
    }

    final TxFeedback feedback;
    if (alert != null) {
      feedback = TxFeedback.alert(alert, month: day);
    } else if (_isEdit) {
      feedback = TxFeedback.toast('Changes saved', month: day);
    } else if (_type == TxType.income) {
      feedback = TxFeedback.toast('Yay! Another ${formatMoney(amount)} stashed!', peanut: true, month: day);
    } else {
      feedback = TxFeedback.toast('Got it! ${formatMoney(amount)} for ${category.name} logged.', month: day);
    }
    if (mounted) Navigator.of(context).pop(feedback);
  }

  Future<void> _delete() async {
    setState(() => _menu = _Menu.none);
    if (!await showConfirmDelete(context, 'Delete this transaction?')) return;
    await ref.read(repositoryProvider).deleteTransaction(widget.existing!.id);
    if (mounted) Navigator.of(context).pop(const TxFeedback.toast('Transaction deleted'));
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final options = (categoriesAsync.value ?? const <TxCategory>[]).where((c) => c.type == _type).toList();
    // Drop a selection that no longer fits (other type, or archived).
    if (categoriesAsync.hasValue && _categoryId != null && !options.any((c) => c.id == _categoryId)) {
      _categoryId = null;
    }
    final selected = options.where((c) => c.id == _categoryId).firstOrNull;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 56,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Back',
                      icon: const Icon(Symbols.arrow_back_rounded),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 4),
                    Expanded(child: Text(_isEdit ? 'Edit transaction' : 'Add transaction', style: fredoka(21))),
                    if (_isEdit)
                      IconButton(
                        tooltip: 'Delete',
                        icon: const Icon(Symbols.delete_rounded),
                        color: Hs.red,
                        style: IconButton.styleFrom(highlightColor: Hs.pinkLight),
                        onPressed: _delete,
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: !categoriesAsync.hasValue
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        _TypeToggle(type: _type, onChanged: _setType),
                        const SizedBox(height: 14),
                        _amountField(),
                        const SizedBox(height: 14),
                        _categoryField(selected, options),
                        const SizedBox(height: 14),
                        FieldBox(
                          label: 'Date',
                          onTap: _pickDate,
                          trailing: const Icon(Symbols.calendar_today_rounded, size: 22, color: Hs.brown),
                          child: _value(Text(formatDate(_date), style: nunito(16, weight: FontWeight.w800))),
                        ),
                        const SizedBox(height: 14),
                        _paymentField(),
                        const SizedBox(height: 14),
                        _noteField(),
                        const SizedBox(height: 14),
                        PrimaryButton(
                          label: _isEdit ? 'Save changes' : 'Add',
                          onPressed: _saving ? null : () => _save(options),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  /// Keeps every field's value line the same height.
  Widget _value(Widget child) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 26),
        child: Align(alignment: Alignment.centerLeft, child: child),
      );

  Widget _amountField() {
    final big = fredoka(32);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldBox(
          label: 'Amount',
          borderColor: _amountError ? Hs.red : Hs.fieldBorder,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          onTap: _amountFocus.requestFocus,
          child: Row(
            children: [
              Text('¥', style: fredoka(28, color: Hs.muted)),
              const SizedBox(width: 6),
              Expanded(
                child: TextField(
                  controller: _amountCtrl,
                  focusNode: _amountFocus,
                  autofocus: !_isEdit,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(9)],
                  style: big,
                  decoration: InputDecoration.collapsed(hintText: '0', hintStyle: big.copyWith(color: Hs.faint)),
                  onTap: () => setState(() => _menu = _Menu.none),
                  onChanged: (_) {
                    if (_amountError) setState(() => _amountError = false);
                  },
                ),
              ),
            ],
          ),
        ),
        if (_amountError) const FieldError('Enter an amount greater than 0'),
      ],
    );
  }

  Widget _categoryField(TxCategory? selected, List<TxCategory> options) {
    final open = _menu == _Menu.category;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldBox(
          label: 'Category',
          borderColor: _categoryError ? Hs.red : (open ? Hs.ink : Hs.fieldBorder),
          onTap: () => _toggleMenu(_Menu.category),
          trailing: const Icon(Symbols.expand_more_rounded, size: 24, color: Hs.brown),
          child: _value(Row(children: [
            if (selected != null) ...[
              CategoryBadge.of(selected, size: 26, iconSize: 17),
              const SizedBox(width: 10),
            ],
            Text(
              selected?.name ?? 'Choose a category',
              style: nunito(16, weight: FontWeight.w800, color: selected == null ? Hs.placeholder : Hs.ink),
            ),
          ])),
        ),
        if (_categoryError) const FieldError('Choose a category'),
        _DropMenu(
          open: open,
          child: GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisExtent: 44,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            children: [
              for (final c in options)
                _MenuOption(
                  selected: c.id == _categoryId,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  onTap: () => setState(() {
                    _categoryId = c.id;
                    _categoryError = false;
                    _menu = _Menu.none;
                  }),
                  child: Row(children: [
                    CategoryBadge.of(c, size: 28, iconSize: 17),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(c.name, overflow: TextOverflow.ellipsis, style: nunito(14, weight: FontWeight.w800)),
                    ),
                  ]),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _paymentField() {
    final open = _menu == _Menu.payment;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldBox(
          label: 'Payment method',
          borderColor: open ? Hs.ink : Hs.fieldBorder,
          onTap: () => _toggleMenu(_Menu.payment),
          trailing: const Icon(Symbols.expand_more_rounded, size: 24, color: Hs.brown),
          child: _value(Text(_payment, style: nunito(16, weight: FontWeight.w800))),
        ),
        _DropMenu(
          open: open,
          child: Column(children: [
            for (final p in paymentMethods)
              SizedBox(
                height: 46,
                child: _MenuOption(
                  selected: p == _payment,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  onTap: () => setState(() {
                    _payment = p;
                    _menu = _Menu.none;
                  }),
                  child: Row(children: [
                    Expanded(child: Text(p, style: nunito(15, weight: FontWeight.w800))),
                    if (p == _payment) const Icon(Symbols.check_rounded, size: 20),
                  ]),
                ),
              ),
          ]),
        ),
      ],
    );
  }

  Widget _noteField() => Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FieldBox(
            label: 'Note (optional)',
            onTap: _noteFocus.requestFocus,
            child: _value(TextField(
              controller: _noteCtrl,
              focusNode: _noteFocus,
              inputFormatters: [LengthLimitingTextInputFormatter(200)],
              textCapitalization: TextCapitalization.sentences,
              style: nunito(16, color: Hs.ink),
              decoration: InputDecoration.collapsed(
                hintText: 'Lunch with Mika',
                hintStyle: nunito(16, color: Hs.faint),
              ),
              onTap: () => setState(() => _menu = _Menu.none),
            )),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: ValueListenableBuilder(
              valueListenable: _noteCtrl,
              builder: (_, value, _) =>
                  Text('${value.text.length}/200', style: nunito(12, color: Hs.muted)),
            ),
          ),
        ],
      );
}

/// Expense / Income segmented switch.
class _TypeToggle extends StatelessWidget {
  const _TypeToggle({required this.type, required this.onChanged});
  final TxType type;
  final ValueChanged<TxType> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget segment(TxType value, String label, IconData icon, Color fill) {
      final on = value == type;
      return Expanded(
        child: GestureDetector(
          onTap: () => onChanged(value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 44,
            decoration: BoxDecoration(
              color: on ? fill : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: on ? Hs.ink : Colors.transparent, width: 2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: 6),
                Text(label, style: nunito(15, weight: FontWeight.w800)),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Hs.peach, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        segment(TxType.expense, 'Expense', Symbols.remove_rounded, Hs.pinkLight),
        const SizedBox(width: 4),
        segment(TxType.income, 'Income', Symbols.add_rounded, Hs.mintLight),
      ]),
    );
  }
}

/// Inline dropdown panel that expands under a field.
class _DropMenu extends StatelessWidget {
  const _DropMenu({required this.open, required this.child});
  final bool open;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSize(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        alignment: Alignment.topCenter,
        child: !open
            ? const SizedBox(width: double.infinity)
            : Container(
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Hs.ink, width: 2),
                  boxShadow: [BoxShadow(color: Hs.ink.withValues(alpha: 0.18), offset: const Offset(0, 6))],
                ),
                child: child,
              ),
      );
}

class _MenuOption extends StatelessWidget {
  const _MenuOption({required this.selected, required this.onTap, required this.child, required this.padding});
  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? Hs.yellowLight : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          hoverColor: Hs.peach,
          child: Padding(padding: padding, child: Align(alignment: Alignment.centerLeft, child: child)),
        ),
      );
}
