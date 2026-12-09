import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Displays a subtle `* Required` legend at the top of multi-field forms.
class FormRequiredLegend extends StatelessWidget {
  const FormRequiredLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: RichText(
        text: TextSpan(
          style: theme.textTheme.labelSmall?.copyWith(
            color: AppColors.mutedWarm,
          ),
          children: const [
            TextSpan(
              text: '* ',
              style: TextStyle(
                color: AppColors.burgundy,
                fontWeight: FontWeight.w700,
              ),
            ),
            TextSpan(text: 'Required'),
          ],
        ),
      ),
    );
  }
}

/// Shared form UX helpers (character counters, focus/scroll on first error).
abstract final class AppFormHelpers {
  /// Hides the character counter until the user reaches 80% of [maxLength].
  static Widget? buildCounterNearLimit(
    BuildContext context, {
    required int currentLength,
    required bool isFocused,
    required int? maxLength,
  }) {
    if (maxLength == null || maxLength <= 0) return null;
    if (currentLength < (maxLength * 0.8).floor()) return null;
    final isAtLimit = currentLength >= maxLength;
    return Text(
      '$currentLength / $maxLength',
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: isAtLimit ? AppColors.danger : AppColors.mutedWarm,
      ),
    );
  }

  /// Validates [formKey], focuses the first invalid [FocusNode] in [checks],
  /// and scrolls it into view. Returns `true` if the form is valid.
  static bool validateAndFocusFirstInvalid(
    GlobalKey<FormState> formKey,
    List<({FocusNode node, bool Function() isInvalid})> checks,
  ) {
    final isValid = formKey.currentState?.validate() ?? false;
    if (isValid) return true;

    for (final item in checks) {
      if (item.isInvalid()) {
        item.node.requestFocus();
        final ctx = item.node.context;
        if (ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            alignment: 0.25,
          );
        }
        break;
      }
    }
    return false;
  }
}
