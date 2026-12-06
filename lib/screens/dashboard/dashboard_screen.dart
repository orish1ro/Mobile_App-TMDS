import 'package:tmds_app/core/utils/currency_format.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../services/app_data.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/money_text.dart';
import '../../widgets/page_container.dart';
import '../../widgets/progress_bar_paid.dart';
import '../../widgets/skeleton_card.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/summary_card.dart';
import '../service/service_detail_screen.dart';
import '../module/module_screen.dart';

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
    final adminName =
        user?.userMetadata?['full_name']?.toString() ??
        user?.userMetadata?['name']?.toString() ??
        user?.email?.split('@').first ??
        'Admin';

    return ListenableBuilder(
      listenable: data,
      builder: (context, _) {
        final theme = Theme.of(context);
        if (data.isLoading) {
          return PageContainer(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.xl,
                110,
              ),
              children: const [
                SkeletonCard(height: 136, lines: 3),
                SizedBox(height: 16),
                SkeletonCard(height: 100, lines: 2),
                SizedBox(height: 12),
                SkeletonCard(height: 100, lines: 2),
              ],
            ),
          );
        }
        final revenue = data.bookings.fold<double>(
          0,
          (sum, b) => sum + b.actualAmountPaid,
        );
        final pendingCount = data.bookings
            .where((b) => b.serviceStatus == 'Pending')
            .length;
        final inProgressCount = data.bookings
            .where(
              (b) =>
                  b.serviceStatus == 'In-Progress' ||
                  b.serviceStatus == 'In Progress' ||
                  b.serviceStatus == 'Working',
            )
            .length;
        final completedCount = data.bookings
            .where((b) => b.serviceStatus == 'Completed')
            .length;

        return PageContainer(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl,
              110,
            ),
          children: [
            Text(
              'YOUR SHOP, AT A GLANCE',
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.mutedWarm,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              () {
                final hour = DateTime.now().hour;
                if (hour < 12) return 'Good morning, $adminName.';
                if (hour < 18) return 'Good afternoon, $adminName.';
                return 'Good evening, $adminName.';
              }(),
              style: theme.textTheme.displayMedium,
            ),
            const SizedBox(height: 16),

            // Revenue Highlight Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.burgundy, AppColors.burgundyDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppRadius.r24),
                boxShadow: AppShadows.softCard,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Revenue Collected',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 6),
                  MoneyText(
                    revenue,
                    style: theme.textTheme.displayLarge?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          '$completedCount Completed',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          '$inProgressCount In Progress',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Quick Actions
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onNavigateToCustomers,
                    icon: const Icon(Icons.people_outline, size: 18),
                    label: const Text('Customers & Services'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onNavigateToPayments,
                    icon: const Icon(Icons.receipt_long, size: 18),
                    label: const Text('Payments'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Metric Summary Grid
            LayoutBuilder(
              builder: (context, constraints) {
                final cards = [
                  SummaryCard(
                    label: 'Customers',
                    value: '${data.bookings.length}',
                    icon: Icons.people_outline,
                    onTap: onNavigateToCustomers,
                  ),
                  SummaryCard(
                    label: 'In-Progress',
                    value: '$inProgressCount',
                    icon: Icons.autorenew,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ModuleScreen(
                          module: AppModule.customers,
                          initialFilter: 'In-Progress',
                        ),
                      ),
                    ),
                  ),
                  SummaryCard(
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
                  SummaryCard(
                    label: 'Staff',
                    value: '${data.employees.length}',
                    icon: Icons.badge_outlined,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ModuleScreen(
                          module: AppModule.employees,
                        ),
                      ),
                    ),
                  ),
                ];

                if (constraints.maxWidth >= 600) {
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (int i = 0; i < cards.length; i++) ...[
                          if (i > 0) const SizedBox(width: 12),
                          Expanded(child: cards[i]),
                        ],
                      ],
                    ),
                  );
                }

                return Column(
                  children: [
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: cards[0]),
                          const SizedBox(width: 12),
                          Expanded(child: cards[1]),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: cards[2]),
                          const SizedBox(width: 12),
                          Expanded(child: cards[3]),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 22),

            // Materials strip (matches 03 · Dashboard.png)
            AppCard(
              color: AppColors.cream,
              borderColor: Colors.transparent,
              child: Row(
                children: [
                  const Icon(
                    Icons.inventory_2_outlined,
                    color: AppColors.burgundy,
                    size: 22,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Materials in stock',
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  Text(
                    '${data.materials.fold<int>(0, (sum, m) => sum + m.quantity)} items',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: AppColors.burgundy,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Recent Bookings Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Recent bookings', style: theme.textTheme.titleMedium),
                if (data.bookings.isNotEmpty)
                  TextButton(
                    onPressed: onNavigateToCustomers,
                    child: const Text('View all'),
                  ),
              ],
            ),
            const SizedBox(height: 8),

            // Clean state if no bookings yet
            if (data.bookings.isEmpty)
              const AppCard(
                child: EmptyState(
                  icon: Icons.directions_car_outlined,
                  title: 'No bookings added yet',
                  hint: 'Tap "Customers & Services" above to enter a new booking.',
                ),
              )
            else
              ...(data.bookings.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt)))
                  .take(4)
                  .map(
                    (booking) => AppCard(
                      margin: const EdgeInsets.only(bottom: 12),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ServiceDetailScreen(booking: booking),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const CircleAvatar(
                                backgroundColor: AppColors.softBurgundy,
                                child: Icon(
                                  Icons.car_repair,
                                  color: AppColors.burgundy,
                                ),
                              ),
                              const SizedBox(width: 12),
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
                                      '${booking.createdAt.month}/${booking.createdAt.day}/${booking.createdAt.year} ${booking.createdAt.hour}:${booking.createdAt.minute.toString().padLeft(2, '0')} • ${booking.vehicleDisplay}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              StatusBadge(booking.serviceStatus),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ProgressBarPaid(
                            value: booking.totalAmount > 0
                                ? booking.actualAmountPaid / booking.totalAmount
                                : 0,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Paid ₱${booking.actualAmountPaid.toCurrency()}',
                                style: theme.textTheme.bodySmall,
                              ),
                              MoneyText(
                                booking.totalAmount,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: AppColors.burgundy,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
          ],
        ),
      );
      },
    );
  }
}

