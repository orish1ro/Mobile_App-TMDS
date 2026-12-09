import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key});
  final String status;

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;

    String displayStatus = status;
    switch (status.trim().toLowerCase()) {
      case 'in-progress':
      case 'in progress':
      case 'inprogress':
      case 'working':
        bg = AppColors.statusInProgressBg;
        fg = AppColors.statusInProgressText;
        displayStatus = 'Working';
        break;
      case 'pending':
        bg = AppColors.infoBg;
        fg = AppColors.infoText;
        break;
      case 'completed':
      case 'complete':
      case 'fully paid':
      case 'paid':
      case 'active':
      case 'released':
        bg = AppColors.successBg;
        fg = AppColors.successText;
        break;
      case 'down payment paid':
      case 'balance due':
      case 'partial':
      case 'partially paid':
        bg = AppColors.warningBg;
        fg = AppColors.warningStrongText;
        break;
      case 'unpaid':
        bg = AppColors.dangerBg;
        fg = AppColors.dangerText;
        break;
      case 'archived':
      default:
        bg = AppColors.neutralBg;
        fg = AppColors.mutedWarm;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: fg.withValues(alpha: 0.18), width: 0.8),
      ),
      child: Text(
        displayStatus,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: fg,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
