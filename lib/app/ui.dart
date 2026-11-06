import 'package:flutter/cupertino.dart';

import 'theme/app_theme.dart';

/// A soft, rounded surface used instead of Material cards.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
    this.onTap,
    this.color,
    this.radius = AppRadius.card,
    this.border,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final Color? color;
  final double radius;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final surface = Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color ?? colors.card,
        borderRadius: BorderRadius.circular(radius),
        border: border,
      ),
      child: Padding(padding: padding, child: child),
    );

    if (onTap == null) return surface;

    return Semantics(
      button: true,
      container: true,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        pressedOpacity: 0.72,
        onPressed: onTap,
        child: surface,
      ),
    );
  }
}

/// Card that hosts a list of [AppListTile]s: keeps the shared inner padding
/// and draws nothing itself when the list is empty.
class AppSection extends StatelessWidget {
  const AppSection({
    super.key,
    required this.title,
    required this.children,
    this.trailing,
    this.footer,
    this.margin = const EdgeInsets.only(bottom: AppSpacing.xl),
    this.compact = false,
  });

  final String title;
  final List<Widget> children;
  final Widget? trailing;
  final String? footer;
  final EdgeInsetsGeometry margin;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final colors = context.colors;
    return Padding(
      padding: margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xs,
              0,
              AppSpacing.xs,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(child: SectionLabel(title, padding: EdgeInsets.zero)),
                ?trailing,
              ],
            ),
          ),
          AppCard(
            padding: EdgeInsets.symmetric(
              vertical: compact ? AppSpacing.xxs : AppSpacing.xs,
            ),
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++)
                  _SectionChild(
                    showDivider: i < children.length - 1,
                    compact: compact,
                    child: children[i],
                  ),
              ],
            ),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xs,
                AppSpacing.sm,
                AppSpacing.xs,
                0,
              ),
              child: Text(
                footer!,
                style: TextStyle(
                  fontSize: AppText.caption,
                  height: 1.3,
                  color: colors.tertiaryLabel,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Draws the hairline between rows of an [AppSection] unless the child already
/// ends with its own trailing separator.
class _SectionChild extends StatelessWidget {
  const _SectionChild({
    required this.child,
    required this.showDivider,
    required this.compact,
  });
  final Widget child;
  final bool showDivider;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (!showDivider) return child;
    return Column(
      children: [
        child,
        Hairline(indent: compact ? AppSpacing.md : 56),
      ],
    );
  }
}

/// Unified settings/navigation row.
///
/// One implementation replaces the two private `_Tile` copies that differed in
/// icon size, indentation and separator offset.
class AppListTile extends StatelessWidget {
  const AppListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.iconColor,
    this.iconBackground = true,
    this.leading,
    this.trailing,
    this.info,
    this.onTap,
    this.showChevron = true,
    this.destructive = false,
    this.dense = false,
    this.tint,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? iconColor;
  final bool iconBackground;
  final Widget? leading;
  final Widget? trailing;

  /// Right-aligned secondary value, e.g. the current theme or a counter.
  final String? info;
  final VoidCallback? onTap;
  final bool showChevron;
  final bool destructive;
  final bool dense;

  /// Background of the whole row, used for selected states.
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tintColor = destructive ? colors.red : (iconColor ?? colors.accent);

    final content = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: dense ? AppSpacing.sm : 10,
      ),
      child: Row(
        children: [
          if (leading != null)
            leading!
          else if (icon != null) ...[
            if (iconBackground)
              Container(
                width: dense ? 28 : 30,
                height: dense ? 28 : 30,
                decoration: BoxDecoration(
                  color: colors.tint(tintColor, 0.11),
                  borderRadius: BorderRadius.circular(AppRadius.chip - 1),
                ),
                child: Icon(icon, size: dense ? 15 : 17, color: tintColor),
              )
            else
              Icon(icon, size: 20, color: tintColor),
            const SizedBox(width: AppSpacing.md),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppText.body,
                    fontWeight: FontWeight.w500,
                    color: destructive ? colors.red : colors.label,
                    letterSpacing: -0.1,
                  ),
                ),
                if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: AppText.caption,
                      color: colors.secondaryLabel,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (info != null)
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.sm),
              child: Text(
                info!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: AppText.body,
                  color: colors.secondaryLabel,
                ),
              ),
            ),
          if (trailing != null)
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.sm),
              child: trailing!,
            ),
          if (showChevron && onTap != null)
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.xs),
              child: Icon(
                CupertinoIcons.chevron_forward,
                size: 14,
                color: colors.tertiaryLabel,
              ),
            ),
        ],
      ),
    );

    if (onTap == null) {
      return tint == null
          ? content
          : DecoratedBox(
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
              child: content,
            );
    }

    return Semantics(
      button: true,
      label: title,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        pressedOpacity: 0.6,
        onPressed: onTap,
        child: tint == null
            ? content
            : DecoratedBox(
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                ),
                child: content,
              ),
      ),
    );
  }
}

/// Horizontal filter chips with a single active value.
class AppChipBar<T extends Object> extends StatelessWidget {
  const AppChipBar({
    super.key,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
    this.scrollable = true,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) labelOf;
  final ValueChanged<T> onSelected;
  final EdgeInsetsGeometry padding;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[
      for (final value in values)
        Padding(
          padding: const EdgeInsets.only(right: AppSpacing.sm),
          child: AppChip(
            label: labelOf(value),
            selected: value == selected,
            onTap: () => onSelected(value),
          ),
        ),
    ];

    if (!scrollable) {
      return Padding(
        padding: padding,
        child: Wrap(spacing: 0, children: chips),
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(children: chips),
    );
  }
}

class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tint = color ?? colors.accent;
    final background = selected
        ? tint
        : colors.tint(colors.secondaryLabel, 0.09);
    final foreground = selected ? const Color(0xFFFFFFFF) : colors.label;

    final content = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      constraints: const BoxConstraints(minHeight: 32),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: AppText.footnote,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: foreground,
              letterSpacing: -0.1,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(0, 44),
        pressedOpacity: 0.7,
        onPressed: onTap,
        child: content,
      ),
    );
  }
}

/// Rounded selector button used for filters and inline pickers.
///
/// Tapping it opens [AppActionSheet] with the provided options, which keeps
/// every screen consistent instead of mixing pickers, chips and buttons.
class AppDropdown<T extends Object> extends StatelessWidget {
  const AppDropdown({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
    this.icon,
    this.activeColor,
    this.expanded = true,
    this.compact = false,
  });

  final String label;
  final List<T> options;
  final T selected;
  final String Function(T value) labelOf;
  final ValueChanged<T> onChanged;
  final IconData? icon;
  final Color? activeColor;
  final bool expanded;
  final bool compact;

  Future<void> _open(BuildContext context) async {
    final choice = await showAppActionSheet<T>(
      context,
      title: label,
      options: options,
      selected: selected,
      labelOf: labelOf,
    );
    if (choice != null && choice != selected) onChanged(choice);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isActive = selected != options.first;
    final tint = activeColor ?? colors.accent;
    final text = labelOf(selected);

    final content = Container(
      constraints: const BoxConstraints(minHeight: 36),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.md : AppSpacing.lg - 2,
        vertical: compact ? 7 : 9,
      ),
      decoration: BoxDecoration(
        color: isActive ? colors.tint(tint, 0.12) : colors.cardElevated,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Row(
        mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 14,
              color: isActive ? tint : colors.secondaryLabel,
            ),
            const SizedBox(width: 6),
          ],
          if (expanded)
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: AppText.footnote,
                  fontWeight: FontWeight.w500,
                  color: isActive ? tint : colors.label,
                ),
              ),
            )
          else
            Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: AppText.footnote,
                fontWeight: FontWeight.w500,
                color: isActive ? tint : colors.label,
              ),
            ),
          const SizedBox(width: AppSpacing.xs),
          Icon(
            CupertinoIcons.chevron_down,
            size: 11,
            color: isActive ? tint : colors.tertiaryLabel,
          ),
        ],
      ),
    );

    return Semantics(
      button: true,
      label: '$label: $text',
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(0, 44),
        pressedOpacity: 0.7,
        onPressed: () => _open(context),
        child: content,
      ),
    );
  }
}

/// Card row that opens [showAppActionSheet] and shows the current value.
///
/// Forms previously hand-rolled this row (icon + label + value + chevron)
/// around a raw [CupertinoButton]; this keeps them on [AppListTile] styling.
class AppPickerTile<T extends Object> extends StatelessWidget {
  const AppPickerTile({
    super.key,
    required this.title,
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
    this.icon,
    this.iconColor,
    this.placeholder,
  });

  final String title;
  final List<T> options;
  final T? selected;
  final String Function(T value) labelOf;
  final ValueChanged<T> onChanged;
  final IconData? icon;
  final Color? iconColor;

  /// Shown instead of the selected label when nothing is picked yet.
  final String? placeholder;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppListTile(
      title: title,
      icon: icon,
      iconColor: iconColor ?? colors.secondaryLabel,
      info: selected == null ? (placeholder ?? title) : labelOf(selected as T),
      onTap: () async {
        final choice = await showAppActionSheet<T>(
          context,
          title: title,
          options: options,
          selected: selected,
          labelOf: labelOf,
        );
        if (choice != null && choice != selected) onChanged(choice);
      },
    );
  }
}

/// Compact labelled value used inside cards ("На счетах · 12 000 ₽").
class AppStatRow extends StatelessWidget {
  const AppStatRow({
    super.key,
    required this.items,
    this.alignment = MainAxisAlignment.spaceBetween,
  });

  final List<AppStat> items;
  final MainAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: alignment,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.md),
          Flexible(child: _AppStatCell(stat: items[i])),
        ],
      ],
    );
  }
}

class AppStat {
  const AppStat({
    required this.label,
    required this.value,
    this.color,
    this.icon,
  });

  final String label;
  final String value;
  final Color? color;
  final IconData? icon;
}

class _AppStatCell extends StatelessWidget {
  const _AppStatCell({required this.stat});

  final AppStat stat;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: '${stat.label}, ${stat.value}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (stat.icon != null) ...[
                Icon(
                  stat.icon,
                  size: 11,
                  color: stat.color ?? colors.tertiaryLabel,
                ),
                const SizedBox(width: 3),
              ],
              Flexible(
                child: Text(
                  stat.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppText.caption,
                    color: colors.tertiaryLabel,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            stat.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: AppText.subhead,
              fontWeight: FontWeight.w600,
              color: stat.color ?? colors.label,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(
    this.text, {
    super.key,
    this.padding = const EdgeInsets.fromLTRB(4, 0, 4, 8),
  });

  final String text;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: AppText.caption,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.75,
          color: context.colors.secondaryLabel,
        ),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.enabled = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final active = enabled && onPressed != null;

    return Semantics(
      label: label,
      button: true,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        pressedOpacity: 0.82,
        onPressed: active ? onPressed : null,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 18),
          decoration: BoxDecoration(
            color: active ? colors.accent : colors.cardElevated,
            borderRadius: BorderRadius.circular(AppRadius.control + 2),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 19,
                  color: active
                      ? const Color(0xFFFFFFFF)
                      : colors.tertiaryLabel,
                ),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: AppText.headline,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                  color: active
                      ? const Color(0xFFFFFFFF)
                      : colors.tertiaryLabel,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.destructive = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tint = destructive ? colors.red : colors.accent;

    return Semantics(
      label: label,
      button: true,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        pressedOpacity: 0.7,
        onPressed: onPressed,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 18),
          decoration: BoxDecoration(
            color: destructive
                ? colors.tint(colors.red, 0.1)
                : colors.cardElevated,
            borderRadius: BorderRadius.circular(AppRadius.control + 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: tint),
                const SizedBox(width: 7),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: AppText.body + 1,
                  fontWeight: FontWeight.w500,
                  color: tint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProgressBar extends StatelessWidget {
  const ProgressBar({
    super.key,
    required this.value,
    this.height = 5,
    this.color,
    this.trackColor,
    this.semanticLabel,
  });

  final double value;
  final double height;
  final Color? color;
  final Color? trackColor;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final clamped = value.clamp(0.0, 1.0);

    final bar = LayoutBuilder(
      builder: (context, constraints) {
        return Container(
          height: height,
          decoration: BoxDecoration(
            color: trackColor ?? colors.cardElevated,
            borderRadius: BorderRadius.circular(height),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              width: constraints.maxWidth * clamped,
              height: height,
              decoration: BoxDecoration(
                color: color ?? colors.accent,
                borderRadius: BorderRadius.circular(height),
              ),
            ),
          ),
        );
      },
    );

    if (semanticLabel == null) return bar;
    return Semantics(
      label: semanticLabel,
      value: '${(clamped * 100).round()}%',
      child: bar,
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.label, {super.key, this.color, this.icon});

  final String label;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tint = color ?? colors.secondaryLabel;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
      decoration: BoxDecoration(
        color: colors.tint(tint, 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: tint),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: tint,
              letterSpacing: -0.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Inline error surface: used by forms that show failures in place instead of
/// interrupting the user with a dialog.
class AppErrorBanner extends StatelessWidget {
  const AppErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md + 2,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: colors.tint(colors.red, 0.12),
        borderRadius: BorderRadius.circular(AppRadius.control + 2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            CupertinoIcons.exclamationmark_circle,
            size: 16,
            color: colors.red,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: AppText.footnote,
                height: 1.35,
                color: colors.red,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class Hairline extends StatelessWidget {
  const Hairline({super.key, this.indent = 0, this.color});

  final double indent;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: indent),
      child: Container(height: 0.5, color: color ?? context.colors.separator),
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.icon,
    this.tint,
  });

  final String label;
  final String value;
  final String? unit;
  final IconData? icon;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final accent = tint ?? colors.accent;

    return Semantics(
      label: '$label, $value${unit == null ? '' : ' $unit'}',
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: accent),
              const SizedBox(height: 10),
            ],
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.6,
                color: colors.label,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (unit != null) ...[
              const SizedBox(height: 1),
              Text(
                unit!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: AppText.footnote,
                  color: colors.secondaryLabel,
                ),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: colors.tertiaryLabel,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 29,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, size: size * 0.58, color: const Color(0xFFFFFFFF)),
    );
  }
}

class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 5,
      decoration: BoxDecoration(
        color: context.colors.tertiaryLabel.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    this.art,
    this.actions = const [],
    this.tip,
  });

  final String title;
  final String message;
  final Widget? art;
  final List<Widget> actions;
  final String? tip;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 12, 28, 36),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (art != null) ...[art!, const SizedBox(height: 28)],
          Semantics(
            header: true,
            label: title,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppText.title,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color: colors.label,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            label: message,
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppText.body,
                height: 1.35,
                color: colors.secondaryLabel,
              ),
            ),
          ),
          if (tip != null && tip!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Semantics(
              label: tip!,
              child: Text(
                tip!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AppText.subhead,
                  height: 1.3,
                  color: colors.secondaryLabel,
                ),
              ),
            ),
          ],
          if (actions.isNotEmpty) ...[const SizedBox(height: 24), ...actions],
        ],
      ),
    );
  }
}

/// iOS-style action sheet with a checkmark on the selected option.
Future<T?> showAppActionSheet<T extends Object>(
  BuildContext context, {
  required String title,
  required List<T> options,
  required String Function(T value) labelOf,
  T? selected,
  String cancelLabel = 'Отмена',
  Widget? header,
}) {
  return showCupertinoModalPopup<T>(
    context: context,
    builder: (sheetContext) {
      final colors = AppColors(CupertinoTheme.brightnessOf(sheetContext));
      return CupertinoActionSheet(
        title: Text(title),
        message: header,
        actions: [
          for (final option in options)
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(sheetContext).pop(option),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (option == selected) ...[
                    Icon(
                      CupertinoIcons.checkmark,
                      size: 16,
                      color: colors.accent,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      labelOf(option),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: option == selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(sheetContext).pop(),
          child: Text(cancelLabel),
        ),
      );
    },
  );
}

/// Confirmation sheet used for destructive row actions.
Future<bool> showAppActionSheetConfirm(
  BuildContext context, {
  required String title,
  String? message,
  String confirmLabel = 'Удалить',
  bool destructive = true,
}) async {
  final result = await showCupertinoModalPopup<bool>(
    context: context,
    builder: (sheetContext) => CupertinoActionSheet(
      title: Text(title),
      message: message == null ? null : Text(message),
      actions: [
        CupertinoActionSheetAction(
          isDestructiveAction: destructive,
          onPressed: () => Navigator.of(sheetContext).pop(true),
          child: Text(confirmLabel),
        ),
      ],
      cancelButton: CupertinoActionSheetAction(
        isDefaultAction: true,
        onPressed: () => Navigator.of(sheetContext).pop(false),
        child: const Text('Отмена'),
      ),
    ),
  );
  return result ?? false;
}

/// Segmented control wrapper: keeps padding and sizing identical everywhere.
class AppSegmented<T extends Object> extends StatelessWidget {
  const AppSegmented({
    super.key,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
  });

  final List<T> values;
  final T selected;
  final String Function(T value) labelOf;
  final ValueChanged<T> onChanged;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: CupertinoSlidingSegmentedControl<T>(
        groupValue: selected,
        backgroundColor: context.colors.cardElevated,
        thumbColor: context.colors.card,
        padding: const EdgeInsets.all(2),
        onValueChanged: (value) {
          if (value != null) onChanged(value);
        },
        children: {
          for (final value in values)
            value: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 6,
              ),
              child: Text(
                labelOf(value),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: AppText.subhead),
              ),
            ),
        },
      ),
    );
  }
}

/// Text input styled as a grouped card row.
///
/// Forms used to wrap a bare [CupertinoTextField] into [AppCard] which left
/// every field without an icon, a readable placeholder colour or consistent
/// height. This widget is the single place that defines those details.
class AppField extends StatelessWidget {
  const AppField({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.icon,
    this.prefixText,
    this.suffix,
    this.keyboardType,
    this.textInputAction,
    this.focusNode,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
    this.maxLines = 1,
    this.textAlign = TextAlign.start,
    this.enabled = true,
    this.obscureText = false,
    this.semanticLabel,
    this.background,
  });

  final TextEditingController controller;
  final String? label;
  final String? hint;
  final IconData? icon;
  final String? prefixText;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final FocusNode? focusNode;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final int maxLines;
  final TextAlign textAlign;
  final bool enabled;
  final bool obscureText;
  final String? semanticLabel;

  /// Overrides the surface colour when the field sits inside a sheet or an
  /// already elevated card.
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final placeholder = hint ?? label;

    return Semantics(
      label: semanticLabel ?? label ?? placeholder,
      textField: true,
      child: AppCard(
        padding: EdgeInsets.zero,
        color: background,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (icon != null)
              Padding(
                padding: const EdgeInsets.only(left: AppSpacing.lg - 2),
                child: Icon(icon, size: 16, color: colors.secondaryLabel),
              ),
            if (prefixText != null)
              Padding(
                padding: const EdgeInsets.only(left: AppSpacing.lg - 2),
                child: Text(
                  prefixText!,
                  style: TextStyle(
                    fontSize: AppText.headline,
                    fontWeight: FontWeight.w500,
                    color: colors.secondaryLabel,
                  ),
                ),
              ),
            Expanded(
              child: CupertinoTextField(
                controller: controller,
                focusNode: focusNode,
                autofocus: autofocus,
                enabled: enabled,
                obscureText: obscureText,
                keyboardType: keyboardType,
                textInputAction: textInputAction,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                maxLines: maxLines,
                textAlign: textAlign,
                placeholder: placeholder,
                style: TextStyle(
                  fontSize: AppText.headline,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.2,
                  color: colors.label,
                ),
                placeholderStyle: TextStyle(
                  fontSize: AppText.headline,
                  fontWeight: FontWeight.w400,
                  color: colors.tertiaryLabel,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 13,
                ),
                decoration: const BoxDecoration(),
              ),
            ),
            if (suffix != null)
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.md),
                child: suffix!,
              ),
          ],
        ),
      ),
    );
  }
}

/// Bottom-sheet date/time picker with a title and an explicit "Готово" button.
///
/// The old inline pickers closed only by tapping outside, which made the value
/// feel unsaved; the sheet now confirms explicitly.
Future<DateTime?> showAppDatePicker(
  BuildContext context, {
  required DateTime initial,
  String title = 'Дата',
  CupertinoDatePickerMode mode = CupertinoDatePickerMode.date,
  DateTime? minimumDate,
  DateTime? maximumDate,
}) {
  var value = initial;

  return showCupertinoModalPopup<DateTime>(
    context: context,
    builder: (sheetContext) {
      final colors = AppColors(CupertinoTheme.brightnessOf(sheetContext));
      return Container(
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
        padding: EdgeInsets.only(
          top: AppSpacing.sm,
          bottom: MediaQuery.of(sheetContext).padding.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.xs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: AppText.headline,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                        color: colors.label,
                      ),
                    ),
                  ),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    onPressed: () => Navigator.of(sheetContext).pop(value),
                    child: Text(
                      'Готово',
                      style: TextStyle(
                        fontSize: AppText.headline,
                        fontWeight: FontWeight.w600,
                        color: colors.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 216,
              child: CupertinoDatePicker(
                mode: mode,
                initialDateTime: initial,
                minimumDate: minimumDate,
                maximumDate: maximumDate,
                onDateTimeChanged: (picked) => value = picked,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      );
    },
  );
}

/// Bottom-sheet text prompt used for short one-line inputs.
///
/// Settings and the task screen both need "ask for one string" sheets; this is
/// the single implementation so titles, paddings and buttons stay identical.
Future<String?> showAppTextInput(
  BuildContext context, {
  required String title,
  String initial = '',
  String? hint,
  String? prefixText,
  TextInputType? keyboardType,
  String confirmLabel = 'Готово',
  bool obscureText = false,
  int maxLines = 1,
}) {
  final controller = TextEditingController(text: initial);
  return showCupertinoModalPopup<String>(
    context: context,
    builder: (sheetContext) {
      final colors = AppColors(CupertinoTheme.brightnessOf(sheetContext));
      void submit() => Navigator.of(sheetContext).pop(controller.text.trim());

      return Container(
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
        padding: EdgeInsets.only(
          top: AppSpacing.sm,
          bottom: MediaQuery.of(sheetContext).padding.bottom + AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Row(
                children: [
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: Text(
                      'Отмена',
                      style: TextStyle(
                        fontSize: AppText.body,
                        color: colors.secondaryLabel,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppText.headline,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                        color: colors.label,
                      ),
                    ),
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: submit,
                    child: Text(
                      confirmLabel,
                      style: TextStyle(
                        fontSize: AppText.body,
                        fontWeight: FontWeight.w600,
                        color: colors.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: AppField(
                controller: controller,
                hint: hint,
                prefixText: prefixText,
                keyboardType: keyboardType,
                obscureText: obscureText,
                maxLines: maxLines,
                autofocus: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => submit(),
              ),
            ),
          ],
        ),
      );
    },
  ).whenComplete(controller.dispose);
}

Future<void> showAppAlert(
  BuildContext context, {
  required String title,
  String? message,
}) {
  return showCupertinoDialog<void>(
    context: context,
    builder: (dialogContext) => CupertinoAlertDialog(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Хорошо'),
        ),
      ],
    ),
  );
}

Future<bool> showAppConfirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = '',
  String cancelLabel = 'Отмена',
  bool destructive = false,
}) async {
  final resolvedConfirmLabel = confirmLabel.isEmpty
      ? (destructive ? 'Удалить' : 'Подтвердить')
      : confirmLabel;
  final result = await showCupertinoDialog<bool>(
    context: context,
    builder: (dialogContext) => CupertinoAlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(cancelLabel),
        ),
        CupertinoDialogAction(
          isDestructiveAction: destructive,
          isDefaultAction: true,
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(resolvedConfirmLabel),
        ),
      ],
    ),
  );

  return result ?? false;
}
