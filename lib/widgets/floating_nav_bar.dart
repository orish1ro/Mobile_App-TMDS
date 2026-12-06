import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    required this.selectedIndex,
    required this.onSelectTab,
    required this.onAddPressed,
    super.key,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onAddPressed;

  static const double _barHeight = 64;
  static const double _fabSize = 56;
  static const double _radius = 34;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: SizedBox(
          height: _barHeight + (_fabSize * 0.35),
          child: Stack(
            alignment: Alignment.bottomCenter,
            clipBehavior: Clip.none,
            children: [
              // Notched translucent pill bar
              SizedBox(
                height: _barHeight,
                width: double.infinity,
                child: CustomPaint(
                  painter: _NotchedPillPainter(
                    radius: _radius,
                    notchRadius: 36,
                    fillColor: Colors.white.withValues(alpha: 0.94),
                    borderColor: AppColors.border,
                  ),
                  child: ClipPath(
                    clipper: _NotchedPillClipper(
                      radius: _radius,
                      notchRadius: 36,
                    ),
                    child: Row(
                      children: [
                        _NavSlot(
                          icon: Icons.home_outlined,
                          selectedIcon: Icons.home_rounded,
                          label: 'Dashboard',
                          isSelected: selectedIndex == 0,
                          onTap: () => onSelectTab(0),
                        ),
                        _NavSlot(
                          icon: Icons.people_outline_rounded,
                          selectedIcon: Icons.people_rounded,
                          label: 'Customers & Services',
                          isSelected: selectedIndex == 1,
                          onTap: () => onSelectTab(1),
                        ),
                        // Center gap for raised "+" button
                        const SizedBox(width: 72),
                        _NavSlot(
                          icon: Icons.receipt_long_outlined,
                          selectedIcon: Icons.receipt_long_rounded,
                          label: 'Payments',
                          isSelected: selectedIndex == 2,
                          onTap: () => onSelectTab(2),
                        ),
                        _NavSlot(
                          icon: Icons.person_outline_rounded,
                          selectedIcon: Icons.person_rounded,
                          label: 'Profile',
                          isSelected: selectedIndex == 3,
                          onTap: () => onSelectTab(3),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Raised center "+" button
              Positioned(
                top: 0,
                child: Semantics(
                  button: true,
                  label: 'Add Customer & Service',
                  child: Tooltip(
                    message: 'Add Customer & Service',
                    child: Container(
                      width: _fabSize,
                      height: _fabSize,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [AppColors.burgundy, AppColors.burgundyDark],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: AppShadows.fabGlow,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: onAddPressed,
                          child: const Center(
                            child: Icon(
                              Icons.add_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavSlot extends StatelessWidget {
  const _NavSlot({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: Tooltip(
          message: label,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isSelected ? selectedIcon : icon,
                      size: 24,
                      color: isSelected
                          ? AppColors.burgundy
                          : AppColors.mutedWarm,
                    ),
                    const SizedBox(height: 4),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: isSelected ? 5 : 0,
                      height: isSelected ? 5 : 0,
                      decoration: const BoxDecoration(
                        color: AppColors.burgundy,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Path _buildNotchedPillPath(Size size, double radius, double notchRadius) {
  final centerX = size.width / 2;
  final r = radius.clamp(0.0, size.height / 2);
  final notchHalf = notchRadius + 10;

  return Path()
    ..moveTo(r, 0)
    ..lineTo(centerX - notchHalf, 0)
    ..cubicTo(
      centerX - notchRadius * 0.85,
      0,
      centerX - notchRadius * 0.72,
      notchRadius * 0.78,
      centerX,
      notchRadius * 0.78,
    )
    ..cubicTo(
      centerX + notchRadius * 0.72,
      notchRadius * 0.78,
      centerX + notchRadius * 0.85,
      0,
      centerX + notchHalf,
      0,
    )
    ..lineTo(size.width - r, 0)
    ..arcToPoint(
      Offset(size.width, r),
      radius: Radius.circular(r),
    )
    ..lineTo(size.width, size.height - r)
    ..arcToPoint(
      Offset(size.width - r, size.height),
      radius: Radius.circular(r),
    )
    ..lineTo(r, size.height)
    ..arcToPoint(
      Offset(0, size.height - r),
      radius: Radius.circular(r),
    )
    ..lineTo(0, r)
    ..arcToPoint(
      Offset(r, 0),
      radius: Radius.circular(r),
    )
    ..close();
}

class _NotchedPillClipper extends CustomClipper<Path> {
  const _NotchedPillClipper({
    required this.radius,
    required this.notchRadius,
  });

  final double radius;
  final double notchRadius;

  @override
  Path getClip(Size size) => _buildNotchedPillPath(size, radius, notchRadius);

  @override
  bool shouldReclip(covariant _NotchedPillClipper oldClipper) =>
      oldClipper.radius != radius || oldClipper.notchRadius != notchRadius;
}

class _NotchedPillPainter extends CustomPainter {
  const _NotchedPillPainter({
    required this.radius,
    required this.notchRadius,
    required this.fillColor,
    required this.borderColor,
  });

  final double radius;
  final double notchRadius;
  final Color fillColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildNotchedPillPath(size, radius, notchRadius);

    // Soft shadow
    canvas.drawShadow(
      path,
      AppColors.inkWarm.withValues(alpha: 0.14),
      14,
      false,
    );

    // Translucent white surface
    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);

    // Subtle border
    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _NotchedPillPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.borderColor != borderColor;
}
