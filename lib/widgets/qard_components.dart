// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../cards.dart';
import '../theme.dart';

/// Shared Expensy-adapted components. Screens compose these instead of
/// hand-rolling Card + ListTile each time. All colors come from the
/// theme — no hardcoded surfaces here.

/// 11px uppercase section label (Expensy SectionHeader).
class QardSectionHeader extends StatelessWidget {
  const QardSectionHeader(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: QardSpacing.tight),
      child: Text(
        label.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: scheme.onSurface.withAlpha(153),
            ),
      ),
    );
  }
}

/// Hero total card (Expensy FintechHeroCard): the single number the
/// screen is about, in a tinted container with a hairline border.
class QardHeroCard extends StatelessWidget {
  const QardHeroCard({
    super.key,
    required this.label,
    required this.value,
    this.sublabel,
    this.icon,
  });

  final String label;
  final String value;
  final String? sublabel;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            scheme.primaryContainer.withAlpha(51),
            scheme.surfaceContainerHighest,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(QardRadii.hero),
        border: Border.all(color: scheme.outlineVariant.withAlpha(102)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: scheme.primary),
                const SizedBox(width: QardSpacing.tight),
              ],
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: scheme.onSurface.withAlpha(153),
                    ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontSize: 32,
                  color: scheme.onSurface,
                ),
          ),
          if (sublabel != null) ...[
            const SizedBox(height: 4),
            Text(
              sublabel!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurface.withAlpha(166),
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Small tinted stat tile with an uppercase label and a bold value
/// (Expensy FintechSummaryChip, as a grid tile).
class QardStatTile extends StatelessWidget {
  const QardStatTile({
    super.key,
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = color ?? scheme.primary;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: accent.withAlpha(26),
        borderRadius: BorderRadius.circular(QardRadii.card),
        border: Border.all(color: accent.withAlpha(77)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.onSurface.withAlpha(153),
                ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: scheme.onSurface,
                ),
          ),
        ],
      ),
    );
  }
}

/// One rounded container holding grouped rows with hairline dividers
/// indented past the leading avatar (Expensy FintechContainedLedger).
/// Children are expected to be ListTiles / rows; dividers are added
/// between them.
class QardLedger extends StatelessWidget {
  const QardLedger({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(Divider(
          indent: QardSpacing.dividerIndent,
          endIndent: QardSpacing.screen,
          height: 1,
          color: scheme.outlineVariant.withAlpha(102),
        ));
      }
      rows.add(children[i]);
    }
    // Material (not a decorated Container): ListTile ink needs a
    // Material ancestor below the painted background.
    return Material(
      color: scheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(QardRadii.card + 2),
        side: BorderSide(color: scheme.outlineVariant.withAlpha(102)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: rows),
    );
  }
}

/// Avatar dot with a person's initial, color rotated from a fixed
/// palette (Expensy lended-people avatars). Color carries no meaning —
/// it only tells people apart.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar(this.name, {super.key, this.size = 44});

  final String name;
  final double size;

  static const _palette = [
    Color(0xFF0F766E),
    Color(0xFF1565C0),
    Color(0xFF6A1B9A),
    Color(0xFFC62828),
    Color(0xFFE65100),
    Color(0xFF2E7D32),
    Color(0xFF00838F),
    Color(0xFF5D4037),
    Color(0xFFAD1457),
    Color(0xFF33691E),
    Color(0xFF4527A0),
    Color(0xFF827717),
    Color(0xFF4E342E),
    Color(0xFF00695C),
  ];

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim()[0];
    final color = _palette[name.hashCode.abs() % _palette.length];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withAlpha(38),
        borderRadius: BorderRadius.circular(size / 4),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: size * 0.45,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

/// Yellow / red card pills. The card rule is Qard's signature — the
/// pills are the one place where strong color is used on list rows.
/// A row shows only the worst card (red beats yellow); the detail
/// screen shows the full breakdown. Two pills side by side overflow
/// narrow (360px) rows, so the row pill is deliberately one pill.
class CardBadges extends StatelessWidget {
  const CardBadges({super.key, required this.cards});

  final CardResult cards;

  @override
  Widget build(BuildContext context) {
    if (cards.red > 0) {
      return _pill(context, 'লাল ${cards.red}', QardColors.cardRed);
    }
    if (cards.yellow > 0) {
      return _pill(context, 'হলুদ ${cards.yellow}', QardColors.cardYellow);
    }
    return const SizedBox.shrink();
  }

  Widget _pill(BuildContext context, String label, Color color) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(38),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withAlpha(102)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: scheme.brightness == Brightness.dark
              ? color
              : Color.lerp(color, Colors.black, 0.25),
        ),
      ),
    );
  }
}

/// Empty state (Expensy EmptyState): faded icon, message, sub-message,
/// optional action. Replaces the bare "কোনো … নেই" cards.
class QardEmptyState extends StatelessWidget {
  const QardEmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.submessage,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? submessage;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              size: 64, color: scheme.onSurface.withAlpha(51)),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(color: scheme.onSurface.withAlpha(204)),
          ),
          if (submessage != null) ...[
            const SizedBox(height: 4),
            Text(
              submessage!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurface.withAlpha(153),
                  ),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.add),
              label: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Label/value definition row for profile cards (replaces the old
/// "label: value" plain-text lines). Empty values show a muted dash.
class ProfileRow extends StatelessWidget {
  const ProfileRow({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final empty = value.trim().isEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurface.withAlpha(153),
                  ),
            ),
          ),
          Expanded(
            child: Text(
              empty ? '—' : value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: empty
                        ? scheme.onSurface.withAlpha(128)
                        : scheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Warning banner for the stored-total mismatch. The stored total is
/// never overwritten — this flag is the whole point, so it gets an
/// icon and a warning container instead of a plain amber card.
class MismatchBanner extends StatelessWidget {
  const MismatchBanner({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.errorContainer.withAlpha(102),
        borderRadius: BorderRadius.circular(QardRadii.card),
        border: Border.all(color: scheme.error.withAlpha(102)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded,
              color: scheme.error, size: 22),
          const SizedBox(width: QardSpacing.item),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: scheme.onErrorContainer,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Handle + title header for modal bottom sheets (Expensy sheet style).
class SheetHeader extends StatelessWidget {
  const SheetHeader({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: scheme.outlineVariant,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurface.withAlpha(153),
                ),
          ),
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}
