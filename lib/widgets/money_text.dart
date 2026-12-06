import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/currency_format.dart';

class MoneyText extends StatelessWidget {
  const MoneyText(
    this.amount, {
    this.prefix = '₱',
    this.style,
    this.maxLines = 1,
    super.key,
  });

  final double amount;
  final String prefix;
  final TextStyle? style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    const baseStyle = TextStyle(
      fontWeight: FontWeight.w800,
      color: AppColors.inkWarm,
      fontFeatures: [FontFeature.tabularFigures()],
    );

    final merged = baseStyle.merge(style).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Text(
      '$prefix${amount.toCurrency()}',
      maxLines: maxLines,
      overflow: maxLines != null ? TextOverflow.ellipsis : null,
      style: merged,
    );
  }
}
