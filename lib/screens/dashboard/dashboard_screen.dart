import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../models/user_profile.dart';
import '../../services/app_data.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/money_text.dart';
import '../../widgets/page_container.dart';
import '../../widgets/skeleton_card.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/summary_card.dart';
import '../customer/add_customer_screen.dart';
import '../module/module_screen.dart';
import '../service/service_detail_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    this.onNavigateToCustomers,
    this.onNavigateToPayments,
    super.key,
  });

  final VoidCallback? onNavigateToCustomers;
  final VoidCallback? onNavigateToPayments;

  @override
  Widget build(BuildContext context) {
    final data = AppData.instance;
    final user = Supabase.instance.client.auth.currentUser;

    return ListenableBuilder(
      listenable: data,
      builder: (context, _) {
        final theme = Theme.of(context);
        final adminName = data.currentProfile?.displayName.isNotEmpty == true
            ? data.currentProfile!.displayName
            : (user?.userMetadata?['full_name']?.toString() ??
                  user?.userMetadata?['name']?.toString() ??
                  user?.email?.split('@').first ??
                  'Admin');

        if (data.isLoading) {
          return PageContainer(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pagePad,
                AppSpacing.md,
                AppSpacing.pagePad,
                112,
              ),
              children: const [
                SkeletonCard(height: 112, lines: 2),
                SizedBox(height: AppSpacing.md),
                SkeletonCard(height: 96, lines: 2),
                SizedBox(height: AppSpacing.md),
                SkeletonCard(height: 96, lines: 2),
              ],
            ),
          );
        }

        final revenue = data.bookings.fold<double>(
          0,
          (sum, b) => sum + b.actualAmountPaid,
        );
        final balanceDue = data.bookings.fold<double>(
          0,
          (sum, b) => sum + b.balance,
        );
        final pendingCount = data.bookings
            .where((b) => b.serviceStatus == 'Pending')
            .length;
        final workingCount = data.bookings
            .where(
              (b) =>
                  b.serviceStatus == 'In-Progress' ||
                  b.serviceStatus == 'In Progress' ||
                  b.serviceStatus == 'Working',
            )
            .length;

        final needsAttention = (data.bookings
                .where((b) => b.serviceStatus == 'Pending' || b.balance > 0)
                .toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt)))
            .take(5)
            .toList();

        final canViewBookings = data.canView(AppModuleKey.bookings);
        final canViewPayments = data.canView(AppModuleKey.payments);
        final canViewRevenue =
            canViewPayments ||
            data.canView(AppModuleKey.reports) ||
            data.canView(AppModuleKey.dashboard);

        return PageContainer(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pagePad,
              AppSpacing.sm,
              AppSpacing.pagePad,
              112,
            ),
            children: [
              Text(
                () {
                  final hour = DateTime.now().hour;
                  if (hour < 12) return 'Good morning, $adminName.';
                  if (hour < 18) return 'Good afternoon, $adminName.';
                  return 'Good evening, $adminName.';
                }(),
                style: theme.textTheme.displayMedium,
              ),
              const SizedBox(height: AppSpacing.md),

              // Primary Action: New booking (52 dp)
              if (data.canEdit(AppModuleKey.bookings)) ...[
                FilledButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AddCustomerScreen(),
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 22),
                  label: const Text('New booking'),
                ),
                const SizedBox(height: AppSpacing.md),
              ],

              // Pending & Working side by side
              if (canViewBookings) ...[
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: SummaryCard(
                          label: 'Pending',
                          value: '$pendingCount',
                          icon: Icons.schedule_outlined,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ModuleScreen(
                                module: AppModule.customers,
                                initialFilter: 'Pending',
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: SummaryCard(
                          label: 'Working',
                          value: '$workingCount',
                          icon: Icons.autorenew_rounded,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ModuleScreen(
                                module: AppModule.customers,
                                initialFilter: 'In Progress',
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],

              // Balance due & Revenue collected in ONE 2-column card
              if (canViewPayments || canViewRevenue) ...[
                AppCard(
                  color: AppColors.cream,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (canViewPayments)
                        Expanded(
                          child: InkWell(
                            onTap: onNavigateToPayments,
                            borderRadius: BorderRadius.circular(AppRadius.r12),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.xs,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Balance due',
                                    style: theme.textTheme.labelMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: MoneyText(
                                      balanceDue,
                                      style: theme.textTheme.titleLarge
                                          ?.copyWith(color: AppColors.inkWarm),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (canViewPayments && canViewRevenue)
                        const SizedBox(width: AppSpacing.md),
                      if (canViewRevenue)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.xs,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Revenue collected',
                                  style: theme.textTheme.labelMedium,
                                ),
                                const SizedBox(height: 2),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: MoneyText(
                                    revenue,
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      color: AppColors.burgundy,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],

              // Needs attention list
              if (canViewBookings || canViewPayments) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Needs attention',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    if (canViewBookings && onNavigateToCustomers != null)
                      TextButton(
                        onPressed: onNavigateToCustomers,
                        child: const Text('See all'),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),

                if (needsAttention.isEmpty)
                  const AppCard(
                    child: EmptyState(
                      icon: Icons.check_circle_outline_rounded,
                      title: 'Nothing needs attention',
                      hint: 'All active bookings are paid and underway.',
                    ),
                  )
                else
                  ...needsAttention.map(
                    (booking) => AppCard(
                      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                      onTap: canViewBookings
                          ? () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    ServiceDetailScreen(booking: booking),
                              ),
                            )
                          : null,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  booking.customerName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  booking.vehicleDisplay,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              StatusBadge(booking.serviceStatus),
                              const SizedBox(height: 4),
                              MoneyText(
                                booking.balance,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: booking.balance > 0
                                      ? AppColors.burgundy
                                      : AppColors.successText,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}
