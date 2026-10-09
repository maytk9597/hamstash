import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/category_icons.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/database.dart';
import '../../providers.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  TxType _type = TxType.expense;

  void _archive(TxCategory c) {
    final repo = ref.read(repositoryProvider);
    repo.archiveCategory(c.id);
    showHsToast(context, '${c.name} archived', actionLabel: 'Undo', onAction: () => repo.restoreCategory(c.id));
  }

  Future<void> _add() async {
    final name = await showDialog<String>(
      context: context,
      barrierColor: Hs.ink.withValues(alpha: 0.45),
      builder: (_) => _AddCategoryDialog(type: _type),
    );
    if (name != null && mounted) showHsToast(context, '$name added');
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(categoriesProvider).value ?? const [];
    final shown = all.where((c) => c.type == _type).toList();

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.only(bottom: 100),
          children: [
            const PageHeader('Categories'),
            _TypeTabs(type: _type, onChanged: (t) => setState(() => _type = t)),
            if (shown.isNotEmpty)
              HsCard(
                child: DividedColumn(children: [
                  for (final c in shown)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                      child: Row(
                        children: [
                          CategoryBadge.of(c),
                          const SizedBox(width: 12),
                          Expanded(child: Text(c.name, style: nunito(15, weight: FontWeight.w800))),
                          IconButton(
                            tooltip: 'Archive',
                            icon: const Icon(Symbols.archive_rounded, size: 22),
                            color: Hs.muted,
                            style: IconButton.styleFrom(minimumSize: const Size(44, 44), highlightColor: Hs.peach),
                            onPressed: () => _archive(c),
                          ),
                        ],
                      ),
                    ),
                ]),
              ),
          ],
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: Tooltip(
            message: 'New category',
            child: PrimaryButton(
              icon: Symbols.add_rounded,
              iconSize: 28,
              width: 58,
              padding: EdgeInsets.zero,
              floating: true,
              onPressed: _add,
            ),
          ),
        ),
      ],
    );
  }
}

class _TypeTabs extends StatelessWidget {
  const _TypeTabs({required this.type, required this.onChanged});
  final TxType type;
  final ValueChanged<TxType> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget tab(TxType value, String label) {
      final on = value == type;
      return Expanded(
        child: GestureDetector(
          onTap: () => onChanged(value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              boxShadow: on ? [BoxShadow(color: Hs.ink.withValues(alpha: 0.15), offset: const Offset(0, 1), blurRadius: 3)] : null,
            ),
            child: Text(label, style: nunito(15, weight: FontWeight.w800)),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Hs.peach, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [tab(TxType.expense, 'Expense'), tab(TxType.income, 'Income')]),
    );
  }
}

/// Pops with the new category's name once it's saved.
class _AddCategoryDialog extends ConsumerStatefulWidget {
  const _AddCategoryDialog({required this.type});
  final TxType type;

  @override
  ConsumerState<_AddCategoryDialog> createState() => _AddCategoryDialogState();
}

class _AddCategoryDialogState extends ConsumerState<_AddCategoryDialog> {
  final _nameCtrl = TextEditingController();
  int _color = categoryColors.first;
  String _icon = categoryIcons.keys.first;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    await ref.read(repositoryProvider).addCategory(
          name: name,
          type: widget.type,
          color: _color,
          iconKey: _icon,
        );
    if (mounted) Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.type == TxType.expense ? 'expense' : 'income';
    final heading = nunito(13, weight: FontWeight.w800, color: Hs.brown);
    final color = Color(_color);

    Widget grid(List<Widget> children, double spacing) => GridView.count(
          crossAxisCount: 6,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: spacing,
          crossAxisSpacing: spacing,
          children: [for (final c in children) Center(child: c)],
        );

    return Dialog(
      backgroundColor: Hs.cream,
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 350),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('New $label category', style: fredoka(22)),
              const SizedBox(height: 14),
              FieldBox(
                label: 'Name',
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: TextField(
                  controller: _nameCtrl,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  inputFormatters: [LengthLimitingTextInputFormatter(50)],
                  style: nunito(16, color: Hs.ink),
                  decoration: InputDecoration.collapsed(hintText: 'Coffee', hintStyle: nunito(16, color: Hs.faint)),
                  onSubmitted: (_) => _save(),
                ),
              ),
              const SizedBox(height: 14),
              Text('Color', style: heading),
              const SizedBox(height: 8),
              grid([
                for (final c in categoryColors)
                  GestureDetector(
                    onTap: () => setState(() => _color = c),
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: c == _color ? Hs.ink : Colors.transparent, width: 2),
                      ),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(color: Color(c), shape: BoxShape.circle),
                        child: c == _color ? const Icon(Symbols.check_rounded, size: 18, color: Colors.white) : null,
                      ),
                    ),
                  ),
              ], 8),
              const SizedBox(height: 14),
              Text('Icon', style: heading),
              const SizedBox(height: 8),
              grid([
                for (final entry in categoryIcons.entries)
                  IconButton(
                    onPressed: () => setState(() => _icon = entry.key),
                    icon: Icon(entry.value, size: 22, color: color),
                    style: IconButton.styleFrom(
                      minimumSize: const Size(44, 44),
                      backgroundColor: entry.key == _icon ? color.withValues(alpha: 0.25) : Colors.transparent,
                    ),
                  ),
              ], 4),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  HsTextButton(label: 'Cancel', onPressed: () => Navigator.pop(context)),
                  const SizedBox(width: 8),
                  HsSolidButton(label: 'Add', onPressed: _save),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
