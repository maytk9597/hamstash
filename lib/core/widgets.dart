import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../data/database.dart';
import '../providers.dart';
import 'category_icons.dart';
import 'formatters.dart';
import 'theme.dart';

const peanutAsset = 'assets/images/peanut.svg';
const peanutOverAsset = 'assets/images/peanut_overbudget.svg';
const appIconAsset = 'assets/images/hamstash_icon.svg';

// ---------------------------------------------------------------- Surfaces

/// White card with a soft outline: the default container for lists.
class HsCard extends StatelessWidget {
  const HsCard({
    super.key,
    required this.child,
    this.margin = const EdgeInsets.symmetric(horizontal: 16),
    this.padding = EdgeInsets.zero,
    this.radius = 22,
  });

  final Widget child;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Padding(
        padding: margin,
        // Material (not Container) so InkWell ripples inside are visible.
        child: Material(
          color: Colors.white,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
            side: const BorderSide(color: Hs.line, width: 1.5),
          ),
          child: Padding(padding: padding, child: child),
        ),
      );
}

/// Card with a thick ink outline and a hard drop shadow, used for highlights.
class PopCard extends StatelessWidget {
  const PopCard({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.margin = EdgeInsets.zero,
    this.padding = EdgeInsets.zero,
    this.radius = 24,
    this.shadow = 4,
  });

  final Widget child;
  final Color color;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double shadow;

  @override
  Widget build(BuildContext context) => Container(
        margin: margin,
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: Hs.ink, width: 2),
          boxShadow: [BoxShadow(color: Hs.ink, offset: Offset(0, shadow))],
        ),
        child: child,
      );
}

/// Children separated by thin dividers, for rows inside an [HsCard].
class DividedColumn extends StatelessWidget {
  const DividedColumn({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, thickness: 1, color: Hs.divider),
            children[i],
          ],
        ],
      );
}

// ---------------------------------------------------------------- Buttons

/// Dark brown button with a hard shadow that presses down when tapped.
class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    super.key,
    this.label,
    this.icon,
    required this.onPressed,
    this.height = 58,
    this.width,
    this.fontSize = 19,
    this.iconSize = 26,
    this.radius = 20,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
    this.floating = false,
  });

  final String? label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final double height;
  final double? width;
  final double fontSize;
  final double iconSize;
  final double radius;
  final EdgeInsetsGeometry padding;

  /// Adds a soft shadow, for buttons floating over content.
  final bool floating;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _down = false;

  void _set(bool down) {
    if (widget.onPressed != null) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    return Semantics(
      button: true,
      enabled: w.onPressed != null,
      label: w.label,
      child: GestureDetector(
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: w.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          height: w.height,
          width: w.width,
          padding: w.padding,
          alignment: Alignment.center,
          transform: Matrix4.translationValues(0, _down ? 3 : 0, 0),
          decoration: BoxDecoration(
            color: w.onPressed == null ? Hs.ink.withValues(alpha: 0.6) : Hs.ink,
            borderRadius: BorderRadius.circular(w.radius),
            boxShadow: [
              BoxShadow(color: Hs.inkDark, offset: Offset(0, _down ? 1 : 4)),
              if (w.floating)
                BoxShadow(color: Hs.ink.withValues(alpha: 0.25), offset: const Offset(0, 10), blurRadius: 24),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (w.icon != null) Icon(w.icon, size: w.iconSize, color: Hs.yellow),
              if (w.icon != null && w.label != null) const SizedBox(width: 6),
              if (w.label != null) Text(w.label!, style: fredoka(w.fontSize, color: Hs.yellow)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Flat text button used in dialogs and sheets.
class HsTextButton extends StatelessWidget {
  const HsTextButton({super.key, required this.label, required this.onPressed, this.color = Hs.brown});
  final String label;
  final VoidCallback? onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: color,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: nunito(15, weight: FontWeight.w800),
        ),
        child: Text(label),
      );
}

/// Small solid button used for dialog confirm actions.
class HsSolidButton extends StatelessWidget {
  const HsSolidButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.background = Hs.ink,
    this.foreground = Hs.yellow,
  });
  final String label;
  final VoidCallback? onPressed;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: nunito(15, weight: FontWeight.w800),
        ),
        child: Text(label),
      );
}

// ---------------------------------------------------------------- Building blocks

/// Category icon on a tinted circle.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({super.key, required this.color, required this.iconKey, this.size = 42, this.iconSize = 22});

  CategoryBadge.of(TxCategory c, {Key? key, double size = 42, double iconSize = 22})
      : this(key: key, color: Color(c.color), iconKey: c.iconKey, size: size, iconSize: iconSize);

  final Color color;
  final String iconKey;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.2), shape: BoxShape.circle),
        child: Icon(iconFor(iconKey), size: iconSize, color: color),
      );
}

/// Rounded progress bar. [fraction] is clamped to 0..1.
class ProgressTrack extends StatelessWidget {
  const ProgressTrack({super.key, required this.fraction, required this.color, this.height = 10});
  final double fraction;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(height / 2);
    return Container(
      height: height,
      decoration: BoxDecoration(color: Hs.divider, borderRadius: radius),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: fraction.clamp(0.0, 1.0),
        heightFactor: 1, // alignment loosens constraints; keep the full bar height
        child: DecoratedBox(decoration: BoxDecoration(color: color, borderRadius: radius)),
      ),
    );
  }
}

/// Colour for a budget bar: green, then amber from 80%, red from 100%.
Color budgetBarColor(double used) =>
    used >= 1 ? Hs.overBar : (used >= 0.8 ? Hs.warnBar : Hs.mint);

/// Peanut the hamster, gently bouncing. [over] shows the worried
/// over-budget pose.
class Peanut extends StatefulWidget {
  const Peanut({super.key, required this.width, this.bounce = true, this.over = false});
  final double width;
  final bool bounce;
  final bool over;

  @override
  State<Peanut> createState() => _PeanutState();
}

class _PeanutState extends State<Peanut> with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
  late final _t = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animate = widget.bounce && !MediaQuery.disableAnimationsOf(context);
    if (animate && !_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    } else if (!animate) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final svg = SvgPicture.asset(
      widget.over ? peanutOverAsset : peanutAsset,
      width: widget.width,
      height: widget.width * (widget.over ? 410 / 400 : 460 / 420),
      semanticsLabel: 'Peanut',
    );
    return AnimatedBuilder(
      animation: _t,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, -10 * _t.value),
        child: Transform.rotate(angle: (-2 + 4 * _t.value) * math.pi / 180, child: child),
      ),
      child: svg,
    );
  }
}

/// Large page title with an optional widget on the right.
class PageHeader extends StatelessWidget {
  const PageHeader(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(22, 10, trailing == null ? 22 : 12, trailing == null ? 4 : 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: fredoka(28)),
            ?trailing,
          ],
        ),
      );
}

/// Small bold label above a group of rows.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.color = Hs.muted, this.padding = const EdgeInsets.fromLTRB(22, 18, 22, 8)});
  final String text;
  final Color color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: padding, child: Text(text, style: nunito(13, weight: FontWeight.w800, color: color)));
}

/// Previous / next month control bound to [selectedMonthProvider].
/// [compact] is the pill used next to page titles.
class MonthSwitcher extends ConsumerWidget {
  const MonthSwitcher({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final ctrl = ref.read(selectedMonthProvider.notifier);

    Widget arrow(IconData icon, String tip, VoidCallback onTap) => IconButton(
          onPressed: onTap,
          tooltip: tip,
          icon: Icon(icon, size: compact ? 22 : 26),
          color: Hs.ink,
          style: IconButton.styleFrom(
            minimumSize: compact ? const Size(44, 40) : const Size(44, 44),
            highlightColor: Hs.yellowLight,
          ),
        );

    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        arrow(Symbols.chevron_left_rounded, 'Previous month', ctrl.previous),
        ConstrainedBox(
          constraints: BoxConstraints(minWidth: compact ? 0 : 96),
          child: Text(formatMonth(month), textAlign: TextAlign.center, style: fredoka(compact ? 16 : 21)),
        ),
        arrow(Symbols.chevron_right_rounded, 'Next month', ctrl.next),
      ],
    );

    if (!compact) return SizedBox(height: 56, child: Center(child: row));
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Hs.line, width: 1.5),
      ),
      child: row,
    );
  }
}

/// White input box with a small label on top, used by every form field.
class FieldBox extends StatelessWidget {
  const FieldBox({
    super.key,
    required this.label,
    required this.child,
    this.trailing,
    this.onTap,
    this.borderColor = Hs.fieldBorder,
    this.padding = const EdgeInsets.fromLTRB(16, 9, 12, 9),
  });

  final String label;
  final Widget child;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color borderColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor, width: 2),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: padding,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(label, style: nunito(12, weight: FontWeight.w800, color: Hs.muted)),
                      const SizedBox(height: 2),
                      child,
                    ],
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 10), trailing!],
              ],
            ),
          ),
        ),
      );
}

/// Red helper text under a field.
class FieldError extends StatelessWidget {
  const FieldError(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
        child: Text(text, style: nunito(13, color: Hs.red)),
      );
}

/// Peanut with a title and a line of text, for empty screens.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, required this.message});
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(32, 24, 32, 0),
        child: Column(
          children: [
            const Peanut(width: 130),
            const SizedBox(height: 16),
            Text(title, textAlign: TextAlign.center, style: fredoka(22)),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: nunito(15, weight: FontWeight.w600, color: Hs.brown, height: 1.45),
              ),
            ),
          ],
        ),
      );
}

// ---------------------------------------------------------------- Feedback

/// Brown toast at the bottom of the screen, optionally with Peanut and an action.
void showHsToast(
  BuildContext context,
  String message, {
  bool peanut = false,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Hs.ink,
      elevation: 8,
      duration: const Duration(seconds: 3),
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      content: Row(
        children: [
          if (peanut) ...[
            ClipOval(
              child: Container(
                width: 44,
                height: 44,
                color: Hs.yellow,
                alignment: Alignment.topCenter,
                child: Transform.translate(
                  offset: const Offset(0, 6),
                  child: SvgPicture.asset(peanutAsset, width: 40, height: 44),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(message, style: nunito(14.5, weight: FontWeight.w800, color: Hs.cream, height: 1.35)),
            ),
          ),
          if (actionLabel != null && onAction != null)
            HsTextButton(
              label: actionLabel,
              color: Hs.yellow,
              onPressed: () {
                messenger.hideCurrentSnackBar();
                onAction();
              },
            ),
        ],
      ),
    ),
  );
}

final _scrim = Hs.ink.withValues(alpha: 0.45);

/// Peanut's budget warning. Returns true if the main button was pressed.
Future<bool> showPeanutModal(
  BuildContext context, {
  required bool over,
  required String title,
  required String body,
  required String primaryLabel,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: _scrim,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 330),
        child: PopCard(
          color: Hs.cream,
          radius: 30,
          shadow: 6,
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 150,
                height: 150,
                alignment: Alignment.center,
                padding: EdgeInsets.only(top: over ? 12 : 14),
                decoration: BoxDecoration(color: over ? Hs.pinkLight : Hs.yellow, shape: BoxShape.circle),
                child: Peanut(width: over ? 116 : 110, over: over),
              ),
              const SizedBox(height: 14),
              Text(title, textAlign: TextAlign.center, style: fredoka(25, height: 1.15)),
              const SizedBox(height: 10),
              Text(
                body,
                textAlign: TextAlign.center,
                style: nunito(15, weight: FontWeight.w600, color: Hs.brown, height: 1.45),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: PrimaryButton(
                  label: primaryLabel,
                  height: 52,
                  fontSize: 17,
                  radius: 18,
                  onPressed: () => Navigator.pop(ctx, true),
                ),
              ),
              const SizedBox(height: 8),
              HsTextButton(label: 'Okay', onPressed: () => Navigator.pop(ctx, false)),
            ],
          ),
        ),
      ),
    ),
  );
  return result ?? false;
}

/// Simple yes/no dialog with a red confirm button.
Future<bool> showConfirmDelete(BuildContext context, String title) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: _scrim,
    builder: (ctx) => Dialog(
      backgroundColor: Hs.cream,
      insetPadding: const EdgeInsets.all(28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 310),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text(title, style: fredoka(22))),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  HsTextButton(label: 'Cancel', onPressed: () => Navigator.pop(ctx, false)),
                  const SizedBox(width: 8),
                  HsSolidButton(
                    label: 'Delete',
                    background: Hs.red,
                    foreground: Colors.white,
                    onPressed: () => Navigator.pop(ctx, true),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
  return result ?? false;
}

/// Cream bottom sheet with a drag handle that moves up with the keyboard.
Future<T?> showHsSheet<T>(BuildContext context, WidgetBuilder builder) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      barrierColor: _scrim,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: SafeArea(
          top: false,
          child: Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: builder(ctx)),
        ),
      ),
    );

// ---------------------------------------------------------------- Dashed outline

/// Rounded dashed outline, used for "add" chips.
class DashedBorder extends StatelessWidget {
  const DashedBorder({super.key, required this.child, this.color = Hs.faint, this.radius = 999});
  final Widget child;
  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _DashedRRectPainter(color, radius), child: child);
}

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter(this.color, this.radius);
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final r = math.min(radius, size.shortestSide / 2);
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(0.75), Radius.circular(r)));
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 9) {
        canvas.drawPath(metric.extractPath(d, d + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter old) => old.color != color || old.radius != radius;
}
