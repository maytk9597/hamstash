import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../onboarding/onboarding_screen.dart';

/// Excel export/import and the privacy policy link plug in here next.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void comingSoon() => showHsToast(context, 'Coming in the next step');

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const PageHeader('Settings'),
        const SectionLabel('Data', color: Hs.link),
        HsCard(
          child: DividedColumn(children: [
            _SettingsRow(
              icon: Symbols.upload_file_rounded,
              title: 'Export to Excel',
              subtitle: '.xlsx with transactions and summary',
              onTap: comingSoon,
            ),
            _SettingsRow(
              icon: Symbols.download_rounded,
              title: 'Import from Excel',
              subtitle: 'Preview and validate before saving',
              onTap: comingSoon,
            ),
          ]),
        ),
        const SectionLabel('About', color: Hs.link, padding: EdgeInsets.fromLTRB(22, 22, 22, 8)),
        HsCard(
          child: DividedColumn(children: [
            _SettingsRow(
              icon: Symbols.pets_rounded,
              title: 'Meet Peanut again',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const OnboardingScreen(replay: true)),
              ),
            ),
            _SettingsRow(
              icon: Symbols.privacy_tip_rounded,
              title: 'Privacy policy',
              trailing: Symbols.open_in_new_rounded,
              onTap: comingSoon, // Required by both stores: link to your hosted policy.
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 28),
          child: Column(
            children: [
              SvgPicture.asset(appIconAsset, width: 56, height: 56),
              const SizedBox(height: 6),
              Text('Hamstash', style: fredoka(17)),
              const SizedBox(height: 2),
              Text('Version 1.0.0', style: nunito(12, color: Hs.muted)),
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.trailing = Symbols.chevron_right_rounded,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final IconData trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 24, color: Hs.brown),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: nunito(15, weight: FontWeight.w800)),
                    if (subtitle != null)
                      Text(subtitle!, style: nunito(13, weight: FontWeight.w600, color: Hs.muted)),
                  ],
                ),
              ),
              Icon(trailing, size: 22, color: Hs.faint),
            ],
          ),
        ),
      );
}
