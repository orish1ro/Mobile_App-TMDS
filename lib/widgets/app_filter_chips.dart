import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Data item for [AppFilterChips] and [AppSegmentedFilter].
class AppFilterChipItem<T> {
  const AppFilterChipItem({
    required this.value,
    required this.label,
    this.count,
  });

  final T value;
  final String label;
  final int? count;
}

/// Wrapping pill filter chips (zero horizontal scroll) with near-black
/// ([AppColors.inkWarm]) selected state and optional item count.
class AppFilterChips<T> extends StatelessWidget {
  const AppFilterChips({
    required this.items,
    required this.selected,
    required this.onSelected,
    this.padding = EdgeInsets.zero,
    this.spacing = AppSpacing.sm,
    super.key,
  });

  final List<AppFilterChipItem<T>> items;
  final T selected;
  final ValueChanged<T> onSelected;
  final EdgeInsetsGeometry padding;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: padding,
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: spacing,
          runSpacing: AppSpacing.sm,
          children: [
            for (final item in items) _buildChip(theme, item),
          ],
        ),
      ),
    );
  }

  Widget _buildChip(ThemeData theme, AppFilterChipItem<T> item) {
    final isSelected = item.value == selected;
    final text = item.count != null
        ? '${item.label} (${item.count})'
        : item.label;

    return ChoiceChip(
      label: Text(text),
      selected: isSelected,
      showCheckmark: false,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      backgroundColor: Colors.white,
      selectedColor: AppColors.inkWarm,
      side: BorderSide(
        color: isSelected ? AppColors.inkWarm : AppColors.border,
      ),
      shape: const StadiumBorder(),
      labelStyle: theme.textTheme.labelMedium?.copyWith(
        color: isSelected ? Colors.white : AppColors.inkWarm,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
      ),
      onSelected: (_) => onSelected(item.value),
    );
  }
}

/// Full-width segmented filter control with equal-width segments that never
/// scroll horizontally, showing optional small counts under each label.
class AppSegmentedFilter<T> extends StatelessWidget {
  const AppSegmentedFilter({
    required this.items,
    required this.selected,
    required this.onSelected,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final List<AppFilterChipItem<T>> items;
  final T selected;
  final ValueChanged<T> onSelected;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: padding,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.xs),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.r20),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            for (int i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.xs),
              Expanded(child: _buildSegment(theme, items[i])),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSegment(ThemeData theme, AppFilterChipItem<T> item) {
    final isSelected = item.value == selected;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onSelected(item.value),
        borderRadius: BorderRadius.circular(AppRadius.r16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.inkWarm : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.r16),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.label,
                  maxLines: 1,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: isSelected ? Colors.white : AppColors.inkWarm,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
              if (item.count != null) ...[
                const SizedBox(height: 1),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${item.count}',
                    maxLines: 1,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 12,
                      color: isSelected ? Colors.white70 : AppColors.mutedWarm,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
