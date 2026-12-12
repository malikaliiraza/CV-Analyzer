import 'package:flutter/material.dart';

import '../../features/analyzer/data/skill_database.dart';
import '../theme/app_theme.dart';

/// A skill chip tinted by its category, with a visible border and readable
/// text in both themes. Colour supports the label; it never replaces it.
class CategorySkillChip extends StatelessWidget {
  const CategorySkillChip({
    super.key,
    required this.skill,
    this.onDeleted,
    this.selected = false,
    this.onTap,
  });

  final String skill;
  final VoidCallback? onDeleted;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final category = SkillDatabase.categories[skill] ?? 'Other';
    final (bg, border, text) = AppTheme.categoryColors(context, category);
    return Semantics(
      label: '$skill, $category${selected ? ', selected' : ''}',
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: border, width: selected ? 2 : 1.2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(Icons.check, size: 14, color: text),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  skill,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: text,
                  ),
                ),
              ),
              if (onDeleted != null) ...[
                const SizedBox(width: 4),
                InkWell(
                  onTap: onDeleted,
                  child: Icon(Icons.close, size: 14, color: text),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Coloured priority tag (High / Medium / Low) — text always present.
class PriorityTag extends StatelessWidget {
  const PriorityTag({super.key, required this.priority});

  final String priority;

  @override
  Widget build(BuildContext context) {
    final (bg, border, text) = AppTheme.priorityColors(context, priority);
    final label = priority.isEmpty
        ? priority
        : '${priority[0].toUpperCase()}${priority.substring(1)}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 1.2),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: text,
        ),
      ),
    );
  }
}

/// A progress bar coloured by band (green/amber/red). Callers always show
/// the numeric value beside it.
class BandBar extends StatelessWidget {
  const BandBar({super.key, required this.percent});

  /// 0-100.
  final num percent;

  @override
  Widget build(BuildContext context) {
    return LinearProgressIndicator(
      value: (percent / 100).clamp(0.0, 1.0),
      backgroundColor: AppTheme.raisedOf(context),
      color: AppTheme.bandColorOf(context, percent),
      minHeight: 7,
      borderRadius: BorderRadius.circular(4),
    );
  }
}

/// Dark-mode toggle for app bars.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({
    super.key,
    required this.isDark,
    required this.onToggle,
  });

  final bool isDark;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
      tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
      onPressed: onToggle,
    );
  }
}

/// Section heading used across tabs.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.subtitle});

  final String text;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppTheme.inkOf(context),
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: TextStyle(fontSize: 13, color: AppTheme.mutedOf(context)),
          ),
        ],
      ],
    );
  }
}
