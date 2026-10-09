import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import 'core/theme.dart';
import 'features/budgets/budgets_screen.dart';
import 'features/categories/categories_screen.dart';
import 'features/home/home_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/reports/reports_screen.dart';
import 'features/settings/settings_screen.dart';
import 'providers.dart';

class ExpenseApp extends ConsumerWidget {
  const ExpenseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onboarded = ref.read(prefsProvider).getBool(onboardedKey) ?? false;
    return MaterialApp(
      title: 'Hamstash',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: onboarded ? const AppShell() : const OnboardingScreen(),
    );
  }
}

class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  static const _pages = [
    HomeScreen(),
    ReportsScreen(),
    BudgetsScreen(),
    CategoriesScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(currentTabProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(index: tab.index, children: _pages),
      ),
      bottomNavigationBar: const _TabBar(),
    );
  }
}

class _TabBar extends ConsumerWidget {
  const _TabBar();

  static const _items = [
    (AppTab.home, 'Home', Symbols.home_rounded),
    (AppTab.reports, 'Reports', Symbols.pie_chart_rounded),
    (AppTab.budgets, 'Budgets', Symbols.savings_rounded),
    (AppTab.categories, 'Categories', Symbols.category_rounded),
    (AppTab.settings, 'Settings', Symbols.settings_rounded),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(currentTabProvider);
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Hs.line, width: 1.5)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
          child: Row(
            children: [
              for (final (tab, label, icon) in _items)
                Expanded(
                  child: _TabItem(
                    label: label,
                    icon: icon,
                    selected: tab == current,
                    onTap: () => ref.read(currentTabProvider.notifier).go(tab),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({required this.label, required this.icon, required this.selected, required this.onTap});
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Hs.ink : Hs.muted;
    return Semantics(
      selected: selected,
      button: true,
      child: InkResponse(
        onTap: onTap,
        radius: 36,
        highlightColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 56,
                height: 30,
                decoration: BoxDecoration(
                  color: selected ? Hs.yellow : Colors.transparent,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(icon, size: 23, fill: selected ? 1 : 0, color: color),
              ),
              const SizedBox(height: 4),
              Text(label, style: nunito(11.5, weight: FontWeight.w800, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
