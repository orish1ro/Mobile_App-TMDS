import 'package:tmds_app/core/utils/currency_format.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../services/app_data.dart';
import '../../widgets/summary_card.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/app_filter_chips.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/money_text.dart';
import '../../widgets/page_container.dart';
import '../../widgets/skeleton_card.dart';
import '../../widgets/status_badge.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTimeRange? selectedDateRange;
  String _selectedPreset = 'all';

  String _formatDateRange(DateTimeRange range) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final s = range.start;
    final e = range.end;
    if (s.year == e.year) {
      if (s.month == e.month) {
        return '${months[s.month - 1]} ${s.day} – ${e.day}, ${s.year}';
      }
      return '${months[s.month - 1]} ${s.day} – ${months[e.month - 1]} ${e.day}, ${s.year}';
    }
    return '${months[s.month - 1]} ${s.day}, ${s.year} – ${months[e.month - 1]} ${e.day}, ${e.year}';
  }

  void _setDatePreset(String preset) {
    final now = DateTime.now();
    setState(() {
      _selectedPreset = preset;
      switch (preset) {
        case '7d':
          selectedDateRange = DateTimeRange(
            start: now.subtract(const Duration(days: 6)),
            end: now,
          );
          break;
        case '30d':
          selectedDateRange = DateTimeRange(
            start: now.subtract(const Duration(days: 29)),
            end: now,
          );
          break;
        case 'month':
          selectedDateRange = DateTimeRange(
            start: DateTime(now.year, now.month, 1),
            end: DateTime(now.year, now.month + 1, 0),
          );
          break;
        case 'all':
        default:
          selectedDateRange = null;
          break;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = AppData.instance;
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: !isWide,
        leading: isWide
            ? null
            : Builder(
                builder: (context) => IconButton(
                  icon: const Icon(Icons.menu, color: AppColors.inkWarm),
                  tooltip: 'Open menu',
                  onPressed: () => Scaffold.of(context).openDrawer(),
                ),
              ),
        title: Text(
          'Reports',
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
      drawer: isWide ? null : const TmdsDrawer(currentRoute: 'Reports'),
      body: ListenableBuilder(
        listenable: data,
        builder: (context, _) {
          final theme = Theme.of(context);
          if (data.isLoading) {
            return PageContainer(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                children: const [
                  SkeletonCard(height: 140, lines: 3),
                  SizedBox(height: 14),
                  SkeletonCard(height: 96, lines: 2),
                  SizedBox(height: 14),
                  SkeletonCard(height: 160, lines: 3),
                ],
              ),
            );
          }

          // Filter bookings based on selected date range
          final filteredBookings = selectedDateRange == null
              ? data.bookings
              : data.bookings.where((b) {
                  final start = DateTime(
                    selectedDateRange!.start.year,
                    selectedDateRange!.start.month,
                    selectedDateRange!.start.day,
                    0, 0, 0,
                  );
                  final end = DateTime(
                    selectedDateRange!.end.year,
                    selectedDateRange!.end.month,
                    selectedDateRange!.end.day,
                    23, 59, 59,
                  );
                  final checkDates = [
                    b.createdAt,
                    if (b.completedAt != null) b.completedAt!,
                  ];
                  return checkDates.any((d) => !d.isBefore(start) && !d.isAfter(end));
                }).toList();

          final revenue = filteredBookings.fold<double>(
            0,
            (sum, item) => sum + item.actualAmountPaid,
          );
          final materials = data.materials.fold<double>(
            0,
            (sum, item) => sum + item.price * item.quantity,
          );
          final totalServicesCount = filteredBookings.fold<int>(
            0,
            (sum, item) => sum + item.services.length,
          );
          final completedCount = filteredBookings
              .where((item) => item.serviceStatus == 'Completed')
              .length;

          // Filter payments in range
          final filteredPayments = filteredBookings
              .where((b) => b.actualAmountPaid > 0)
              .toList();

          return PageContainer(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          Text(
            'Business performance',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Live overview filtered by custom calendar date range',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.lg),

          // Date Range Selector Button
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.date_range, color: AppColors.burgundy, size: 20),
                    const SizedBox(width: 8),
                    Text('Date Range Filter', style: theme.textTheme.titleSmall),
                    const Spacer(),
                    if (selectedDateRange != null)
                      TextButton(
                        onPressed: () => _setDatePreset('all'),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          minimumSize: const Size(0, 48),
                        ),
                        child: const Text('Reset to All Time'),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: () async {
                    final now = DateTime.now();
                    final picked = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime(2020),
                      lastDate: now.add(const Duration(days: 365)),
                      initialDateRange: selectedDateRange ??
                          DateTimeRange(
                            start: now.subtract(const Duration(days: 7)),
                            end: now,
                          ),
                      builder: (context, child) => Theme(
                        data: Theme.of(context).copyWith(
                          colorScheme: const ColorScheme.light(
                            primary: AppColors.burgundy,
                            onPrimary: Colors.white,
                            onSurface: AppColors.inkWarm,
                          ),
                        ),
                        child: child!,
                      ),
                    );
                    if (picked != null) {
                      setState(() {
                        selectedDateRange = picked;
                        _selectedPreset = '';
                      });
                    }
                  },
                  borderRadius: BorderRadius.circular(AppRadius.r16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(AppRadius.r16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_month, color: AppColors.burgundy, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            selectedDateRange == null
                                ? 'All Time (Tap to pick date range)'
                                : _formatDateRange(selectedDateRange!),
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: selectedDateRange == null
                                  ? AppColors.mutedWarm
                                  : AppColors.inkWarm,
                            ),
                          ),
                        ),
                        const Icon(Icons.arrow_drop_down, color: AppColors.inkWarm),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                // Quick Preset Chips
                AppFilterChips<String>(
                  selected: _selectedPreset,
                  onSelected: _setDatePreset,
                  items: const [
                    AppFilterChipItem(value: '7d', label: 'Last 7 Days'),
                    AppFilterChipItem(value: '30d', label: 'Last 30 Days'),
                    AppFilterChipItem(value: 'month', label: 'This Month'),
                    AppFilterChipItem(value: 'all', label: 'All Time'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Progress indicator card (matches 16 · Reports.png)
          AppCard(
            color: AppColors.cream,
            borderColor: Colors.transparent,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.softBurgundy,
                  borderRadius: BorderRadius.circular(AppRadius.r12),
                ),
                child: const Icon(Icons.insights_outlined, color: AppColors.burgundy),
              ),
              title: Text(
                selectedDateRange == null
                    ? 'All-time progress'
                    : _formatDateRange(selectedDateRange!),
                style: theme.textTheme.titleSmall,
              ),
              subtitle: Text(
                _progressMessage(revenue, totalServicesCount),
                style: theme.textTheme.bodySmall,
              ),
              trailing: StatusBadge(
                _progressLabel(revenue) == 'HIGH' ? 'Active' : 'Partial',
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 4 summary cards
          LayoutBuilder(
            builder: (context, constraints) {
              final cards = [
                SummaryCard(
                  label: 'Total services',
                  value: '$totalServicesCount',
                  icon: Icons.car_repair_outlined,
                ),
                SummaryCard(
                  label: 'Completed',
                  value: '$completedCount',
                  icon: Icons.check_circle_outline,
                ),
                SummaryCard(
                  label: 'Collected',
                  value: '₱${revenue.toCurrency()}',
                  icon: Icons.payments_outlined,
                ),
                SummaryCard(
                  label: 'Materials Value',
                  value: '₱${materials.toCurrency()}',
                  icon: Icons.inventory_2_outlined,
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
          const SizedBox(height: 20),

          // Recent payment collections in selected range
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Payment Collections', style: theme.textTheme.titleMedium),
                    Text(
                      '${filteredPayments.length} entries',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (filteredPayments.isEmpty)
                  EmptyState(
                    icon: Icons.payments_outlined,
                    title: 'No payment collections',
                    hint: selectedDateRange == null
                        ? 'No payments recorded yet.'
                        : 'No payment collections found in ${_formatDateRange(selectedDateRange!)}.',
                  )
                else
                  ...filteredPayments
                      .take(8)
                      .map(
                        (booking) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                                    Text(
                                      '${booking.vehicleDisplay} • Status: ${booking.serviceStatus}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  MoneyText(
                                    booking.actualAmountPaid,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: AppColors.burgundy,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  StatusBadge(booking.paymentStatus),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
              ],
            ),
          ),
        ],
      ),
    );
        },
      ),
    );
  }

  String _progressLabel(double revenue) => revenue >= 10000 ? 'HIGH' : 'LOW';

  String _progressMessage(double revenue, int services) => revenue >= 10000
      ? 'Revenue and service activity are strong for this selected range.'
      : 'Activity is low for this selected date range (indicator: LOW).';
}

