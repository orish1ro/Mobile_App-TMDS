import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class TmdsLogo extends StatelessWidget {
  const TmdsLogo({
    this.size = 48,
    this.backgroundColor = Colors.transparent,
    super.key,
  });

  final double size;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: ClipOval(
        child: Image.asset(
          'lib/assets/logo.png',
          width: size,
          height: size,
          fit: BoxFit.contain,
          semanticLabel: 'TMDS logo',
          errorBuilder: (context, error, stackTrace) => Icon(
            Icons.directions_car_filled_rounded,
            size: size * 0.55,
            color: AppColors.burgundy,
            semanticLabel: 'TMDS logo',
          ),
        ),
      ),
    );
  }
}
