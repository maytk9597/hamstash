import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../providers.dart';

/// Three intro pages with Peanut. Shown on first launch, and again from
/// Settings when [replay] is true (then it just closes when finished).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.replay = false});
  final bool replay;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _ctas = ['Nice to meet you!', 'Next', "Let's start stashing!"];
  final _pager = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(prefsProvider).setBool(onboardedKey, true);
    if (!mounted) return;
    if (widget.replay) {
      Navigator.of(context).pop();
    } else {
      ref.read(currentTabProvider.notifier).go(AppTab.home);
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AppShell()));
    }
  }

  void _next() {
    if (_page < 2) {
      _pager.nextPage(duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Hs.yellow,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 48,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(children: [
                      SvgPicture.asset(appIconAsset, width: 34, height: 34),
                      const SizedBox(width: 8),
                      Text('Hamstash', style: fredoka(20)),
                    ]),
                    HsTextButton(label: 'Skip', onPressed: _finish),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pager,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: const [
                    _OnboardingPage(
                      art: _HelloArt(),
                      title: "Hi, I'm Peanut!",
                      body: "I'm the hamster in charge of your stash. Log what you spend and earn, and I'll keep every yen in order.",
                    ),
                    _OnboardingPage(
                      art: _LogArt(),
                      title: 'Log it in a few taps',
                      body: 'Add an amount, pick a category, done. I sort everything by month so you can see where the money went.',
                    ),
                    _OnboardingPage(
                      art: _BudgetArt(),
                      title: "I'll watch your budgets",
                      body: 'Set a monthly limit per category. I squeak at 80% and sound the alarm at 100%.',
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 3; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _page == i ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _page == i ? Hs.ink : Hs.ink.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                  ],
                ),
              ),
              PrimaryButton(label: _ctas[_page], onPressed: _next),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.art, required this.title, required this.body});
  final Widget art;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          child: Column(
            children: [
              art,
              const SizedBox(height: 22),
              Text(title, textAlign: TextAlign.center, style: fredoka(30, height: 1.1)),
              const SizedBox(height: 18),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Text(
                  body,
                  textAlign: TextAlign.center,
                  style: nunito(16, weight: FontWeight.w600, color: Hs.brown, height: 1.5),
                ),
              ),
            ],
          ),
        ),
      );
}

class _HelloArt extends StatelessWidget {
  const _HelloArt();

  @override
  Widget build(BuildContext context) => Container(
        width: 250,
        height: 250,
        alignment: Alignment.center,
        padding: const EdgeInsets.only(top: 18),
        decoration: const BoxDecoration(color: Hs.yellowLight, shape: BoxShape.circle),
        child: const Peanut(width: 190),
      );
}

/// Peanut peeking over a sample card. [left] picks which side Peanut sits on.
class _PeekingArt extends StatelessWidget {
  const _PeekingArt({required this.card, this.left = false});
  final Widget card;
  final bool left;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 300,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(top: 0, left: left ? 18 : null, right: left ? null : 18, child: const Peanut(width: 86)),
            Padding(padding: const EdgeInsets.only(top: 70), child: card),
          ],
        ),
      );
}

class _LogArt extends StatelessWidget {
  const _LogArt();

  @override
  Widget build(BuildContext context) {
    Widget row(String name, String key, Color color, String amount, Color amountColor) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            CategoryBadge(color: color, iconKey: key, size: 40),
            const SizedBox(width: 12),
            Expanded(child: Text(name, style: nunito(15, weight: FontWeight.w800))),
            Text(amount, style: fredoka(15, color: amountColor)),
          ]),
        );

    return _PeekingArt(
      card: PopCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: DividedColumn(children: [
          row('Food', 'food', const Color(0xFFE57373), '-¥1,280', Hs.red),
          row('Transport', 'transport', const Color(0xFF64B5F6), '-¥420', Hs.red),
          row('Salary', 'salary', const Color(0xFF81C784), '+¥268,000', Hs.green),
        ]),
      ),
    );
  }
}

class _BudgetArt extends StatelessWidget {
  const _BudgetArt();

  @override
  Widget build(BuildContext context) {
    Widget bar(String name, String status, Color statusColor, double used) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(name, style: nunito(14, weight: FontWeight.w800)),
                Text(status, style: nunito(14, weight: FontWeight.w800, color: statusColor)),
              ],
            ),
            const SizedBox(height: 6),
            ProgressTrack(fraction: used, color: budgetBarColor(used), height: 12),
          ],
        );

    return _PeekingArt(
      left: true,
      card: PopCard(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          bar('Food', '84% · Squeak!', Hs.warnText, 0.84),
          const SizedBox(height: 14),
          bar('Entertainment', '108% · Over!', Hs.red, 1.08),
          const SizedBox(height: 14),
          bar('Transport', '35%', Hs.green, 0.35),
        ]),
      ),
    );
  }
}
