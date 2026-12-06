import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Data item for [AppFilterChips].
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

/// Unified horizontal pill filter chips with near-black ([AppColors.inkWarm])
/// selected state and optional item count.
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
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            if (i > 0) SizedBox(width: spacing),
            _buildChip(theme, items[i]),
          ],
        ],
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
