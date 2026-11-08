import 'package:tmds_app/core/utils/currency_format.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/customer_booking.dart';
import '../../services/app_data.dart';
import '../../widgets/status_badge.dart';

class ServiceDetailScreen extends StatefulWidget {
  const ServiceDetailScreen({required this.booking, super.key});
  final CustomerBooking booking;

  @override
  State<ServiceDetailScreen> createState() => _ServiceDetailScreenState();
}

class _ServiceDetailScreenState extends State<ServiceDetailScreen> {
  late CustomerBooking _booking;

  @override
  void initState() {
    super.initState();
    _booking = widget.booking;
  }

  Future<void> _changeServiceStatus(String newStatus) async {
    if (newStatus == 'Archived') {
      if (_booking.serviceStatus != 'Released') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Only released services can be archived'),
          ),
        );
        return;
      }
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Archive service?'),
          content: const Text('Are you sure you want to archive this service?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Archive'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      if (AppData.instance.archiveBooking(_booking.id) && mounted) {
        Navigator.pop(context);
      }
      return;
    }

    if (newStatus == 'Released') {
      if (_booking.balance > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cannot release! The payment must be fully paid first.'),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Release vehicle?'),
          content: const Text('Do you really want to release this vehicle? Once released, it will automatically go to archives.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Release'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      
      AppData.instance.updateBookingServiceStatus(_booking.id, 'Released');
      AppData.instance.archiveBooking(_booking.id);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Vehicle released and moved to archives'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context);
      }
      return;
    }

    if (_booking.serviceStatus == 'Released') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Once released, you cannot go back to Completed, In-Progress, etc.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }
    
    try {
      final errorMessage = AppData.instance.updateBookingServiceStatus(
        _booking.id,
        newStatus,
      );
      if (errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }
      setState(
        () => _booking = AppData.instance.bookings.firstWhere(
          (booking) => booking.id == _booking.id,
        ),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Service Status updated to $newStatus'),
          backgroundColor: AppColors.burgundy,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating status: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.ink),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Service Details',
          style: TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // Customer Summary Card
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppColors.border),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Customer Name',
                        style: TextStyle(color: AppColors.muted, fontSize: 13),
                      ),
                      Text(
                        _booking.customerName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Phone Number',
                        style: TextStyle(color: AppColors.muted, fontSize: 13),
                      ),
                      Text(
                        _booking.phone.isNotEmpty ? _booking.phone : 'N/A',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Vehicle',
                        style: TextStyle(color: AppColors.muted, fontSize: 13),
                      ),
                      Text(
                        _booking.vehicleDisplay,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20),

                  // Separate Service Status & Payment Status
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Service Status',
                        style: TextStyle(color: AppColors.muted, fontSize: 13),
                      ),
                      Row(
                        children: [
                          StatusBadge(_booking.serviceStatus),
                          PopupMenuButton<String>(
                            icon: const Icon(
                              Icons.arrow_drop_down,
                              color: AppColors.muted,
                              size: 20,
                            ),
                            onSelected: _changeServiceStatus,
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'Pending',
                                child: Text('Pending'),
                              ),
                              PopupMenuItem(
                                value: 'In-Progress',
                                child: Text('In-Progress'),
                              ),
                              PopupMenuItem(
                                value: 'Completed',
                                child: Text('Completed'),
                              ),
                              PopupMenuItem(
                                value: 'Released',
                                child: Text('Released'),
                              ),
                              PopupMenuItem(
                                value: 'Archived',
                                child: Text('Archive'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Payment Status',
                        style: TextStyle(color: AppColors.muted, fontSize: 13),
                      ),
                      Row(children: [StatusBadge(_booking.paymentStatus)]),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Services Applied Section
          const Text(
            'Services Applied',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),

          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppColors.border),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  ..._booking.services.map(
                    (service) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  service.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: AppColors.ink,
                                  ),
                                ),
                                if (service.assignedWorkers.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      'Assigned: ${service.assignedWorkers.join(', ')}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Text(
                            '₱${service.price.toCurrency()}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total Due',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: AppColors.burgundy,
                        ),
                      ),
                      Text(
                        '₱${_booking.totalAmount.toCurrency()}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: AppColors.burgundy,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Payment Summary & Installment Record Card
          Card(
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
                        'Total Due',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '₱${_booking.totalAmount.toCurrency()}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total Paid',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '₱${_booking.actualAmountPaid.toCurrency()}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Remaining Balance',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '₱${_booking.balance.toCurrency()}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: _booking.balance > 0
                              ? AppColors.burgundy
                              : AppColors.success,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Payments are recorded in the Payments section.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),

                  // Payment History Audit Trail
                  if (_booking.paymentHistory.isNotEmpty) ...[
                    const Divider(height: 24),
                    const Text(
                      'Payment History',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._booking.paymentHistory.map(
                      (txn) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${txn.date.month}/${txn.date.day}/${txn.date.year} (${txn.method})${txn.note.isNotEmpty ? ' - ${txn.note}' : ''}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.muted,
                              ),
                            ),
                            Text(
                              '₱${txn.amount.toCurrency()}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: AppColors.success,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Delete Service Button
          OutlinedButton.icon(
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Delete service record?'),
                  content: const Text(
                    'This will delete the service and all related payment logs.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
              if (confirmed == true && context.mounted) {
                AppData.instance.removeBooking(_booking.id);
                Navigator.pop(context);
              }
            },
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete Service Record'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              side: const BorderSide(color: Colors.red),
              minimumSize: const Size.fromHeight(48),
            ),
          ),
          const SizedBox(height: 14),

          const SizedBox(height: 30),
        ],
      ),
    );
  }
}

