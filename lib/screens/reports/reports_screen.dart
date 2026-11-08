import 'package:tmds_app/core/utils/currency_format.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../services/app_data.dart';
import '../../widgets/summary_card.dart';
import '../../widgets/app_drawer.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTimeRange? selectedDateRange;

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

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu, color: AppColors.ink),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: const Text(
          'Reports',
          style: TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
      ),
      drawer: const TmdsDrawer(currentRoute: 'Reports'),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'Business performance',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Live overview filtered by custom calendar date range',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 16),

          // Date Range Selector Button
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppColors.border),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.date_range, color: AppColors.burgundy, size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'Date Range Filter',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.ink),
                      ),
                      const Spacer(),
                      if (selectedDateRange != null)
                        TextButton(
                          onPressed: () => _setDatePreset('all'),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            minimumSize: Size.zero,
                          ),
                          child: const Text('Reset to All Time', style: TextStyle(color: AppColors.burgundy, fontSize: 12, fontWeight: FontWeight.w700)),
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
                              onSurface: AppColors.ink,
                            ),
                          ),
                          child: child!,
                        ),
                      );
                      if (picked != null) {
                        setState(() => selectedDateRange = picked);
                      }
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.paper,
                        borderRadius: BorderRadius.circular(8),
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
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: selectedDateRange == null ? AppColors.muted : AppColors.ink,
                              ),
                            ),
                          ),
                          const Icon(Icons.arrow_drop_down, color: AppColors.ink),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Quick Preset Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: [
                        _buildPresetChip('Last 7 Days', '7d'),
                        const SizedBox(width: 6),
                        _buildPresetChip('Last 30 Days', '30d'),
                        const SizedBox(width: 6),
                        _buildPresetChip('This Month', 'month'),
                        const SizedBox(width: 6),
                        _buildPresetChip('All Time', 'all'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Progress indicator card
          Card(
            child: ListTile(
              leading: const Icon(Icons.insights_outlined, color: AppColors.burgundy),
              title: Text(
                selectedDateRange == null
                    ? 'All-Time Progress'
                    : _formatDateRange(selectedDateRange!),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              subtitle: Text(_progressMessage(revenue, totalServicesCount)),
              trailing: Text(
                _progressLabel(revenue),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: _progressLabel(revenue) == 'HIGH'
                      ? AppColors.success
                      : AppColors.warning,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),

          // 4 summary cards
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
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
            ],
          ),
          const SizedBox(height: 20),

          // Recent payment collections in selected range
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppColors.border),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Payment Collections',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        '${filteredPayments.length} entries',
                        style: const TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (filteredPayments.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        selectedDateRange == null
                            ? 'No payments recorded yet.'
                            : 'No payment collections found in ${_formatDateRange(selectedDateRange!)}.',
                        style: const TextStyle(color: AppColors.muted),
                      ),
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
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      booking.customerName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      '${booking.vehicleDisplay} • Status: ${booking.serviceStatus}',
                                      style: const TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '₱${booking.actualAmountPaid.toCurrency()}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.burgundy,
                                        fontSize: 15,
                                      ),
                                    ),
                                    Text(
                                      booking.paymentStatus,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: booking.paymentStatus == 'Paid'
                                            ? AppColors.success
                                            : AppColors.warning,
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
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPresetChip(String label, String preset) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
      backgroundColor: Colors.white,
      side: const BorderSide(color: AppColors.border),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
      visualDensity: VisualDensity.compact,
      onPressed: () => _setDatePreset(preset),
    );
  }

  String _progressLabel(double revenue) => revenue >= 10000 ? 'HIGH' : 'LOW';

  String _progressMessage(double revenue, int services) => revenue >= 10000
      ? 'Revenue and service activity are strong for this selected range.'
      : 'Activity is low for this selected date range (indicator: LOW).';
}

