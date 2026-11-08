import 'package:tmds_app/core/utils/currency_format.dart';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/customer_booking.dart';
import '../../models/employee.dart';
import '../../models/employee_payout.dart';
import '../../models/material.dart';
import '../../models/service_item.dart';
import '../../services/app_data.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/status_badge.dart';
import 'add_material_screen.dart';
import '../customer/add_customer_screen.dart';
import '../service/receipt_screen.dart';
import '../service/service_detail_screen.dart';

enum AppModule { customers, services, employees, materials, payments, archives }

class ModuleScreen extends StatefulWidget {
  const ModuleScreen({
    required this.module,
    this.embedded = false,
    this.initialFilter,
    super.key,
  });

  final AppModule module;
  final bool embedded;
  final String? initialFilter;

  @override
  State<ModuleScreen> createState() => _ModuleScreenState();
}

class _ModuleScreenState extends State<ModuleScreen> {
  final searchController = TextEditingController();
  String _selectedFilter = 'All';
  String _paymentFilter = 'All';
  String _employeeRoleFilter = 'All roles';
  String _archiveDateFilter = 'All';
  String _archiveCategoryFilter = 'Customer & Services';
  DateTimeRange? _archiveDateRange;

  @override
  void initState() {
    super.initState();
    if (widget.initialFilter != null) {
      _selectedFilter = widget.initialFilter!;
    }
  }

  String get title => switch (widget.module) {
    AppModule.customers || AppModule.services => 'Customers & Services',
    AppModule.employees => 'Employees',
    AppModule.materials => 'Material Records',
    AppModule.payments => 'Payments',
    AppModule.archives => 'Archives',
  };

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final minute = dt.minute.toString().padLeft(2, '0');
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year} • $hour:$minute $period';
  }

  String _formatDateShort(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  void _openAddCustomerAndService() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddCustomerScreen()),
    );
    if (result == true && mounted) {
      setState(() {});
    }
  }

  void _openServiceDetails(CustomerBooking booking) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ServiceDetailScreen(booking: booking)),
    );
    if (mounted) setState(() {});
  }

  Future<void> _changeCustomerServiceStatus(
    CustomerBooking booking,
    String newStatus,
  ) async {
    if (newStatus == 'Archived') {
      await _archiveCustomerBooking(booking);
      return;
    }



    final error = AppData.instance.updateBookingServiceStatus(
      booking.id,
      newStatus,
    );
    if (error != null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: Colors.redAccent),
        );
      }
      return;
    }
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Status updated to $newStatus for ${booking.customerName}',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Future<void> _archiveCustomerBooking(CustomerBooking booking) async {
    if (booking.balance > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Cannot archive! The payment must be fully paid first.',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    if (booking.serviceStatus != 'Released') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Only released vehicles can be archived! Please release the vehicle first.',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Warning: Archive Record?'),
        content: Text(
          'Are you sure you want to archive ${booking.customerName}\'s booking? This moves it to Archives.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.burgundy),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = AppData.instance.archiveBooking(booking.id);
      if (success && mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${booking.customerName} moved to Archives.'),
            backgroundColor: AppColors.burgundy,
          ),
        );
      }
    }
  }

  Future<void> _editCustomerBooking(CustomerBooking booking) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddCustomerScreen(booking: booking)),
    );
    if (result == true && mounted) {
      setState(() {});
    }
  }

  void _confirmDeleteCustomerBooking(CustomerBooking booking) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Colors.redAccent,
              size: 24,
            ),
            SizedBox(width: 8),
            Text(
              'Delete Booking?',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to permanently delete the booking for ${booking.customerName} (${booking.vehicleDisplay})? This action cannot be undone.',
          style: const TextStyle(fontSize: 14, color: AppColors.ink),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.muted),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () {
              AppData.instance.removeBooking(booking.id);
              Navigator.pop(ctx);
              if (mounted) {
                setState(() {});
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Booking for ${booking.customerName} deleted.',
                    ),
                    backgroundColor: Colors.redAccent,
                  ),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmArchiveFromPayment(CustomerBooking booking) async {
    if (booking.balance > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Cannot archive! The payment must be fully paid first.',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.archive_outlined, color: AppColors.burgundy, size: 22),
            SizedBox(width: 8),
            Text(
              'Archive Record',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to archive this record for ${booking.customerName} (${booking.vehicleDisplay})? This will move it to the Archives section.',
          style: const TextStyle(fontSize: 14, color: AppColors.ink),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.muted),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.burgundy),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      booking.serviceStatus = 'Released';
      booking.isArchived = true;
      AppData.instance.updateBooking(booking);
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${booking.customerName} moved to Archives.'),
            backgroundColor: AppColors.burgundy,
          ),
        );
      }
    }
  }

  Future<void> _confirmRestoreBooking(CustomerBooking booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.unarchive_outlined, color: AppColors.burgundy, size: 22),
            SizedBox(width: 8),
            Text(
              'Restore Record?',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to restore ${booking.customerName}\'s booking back to active records?',
          style: const TextStyle(fontSize: 14, color: AppColors.ink),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.muted),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.burgundy),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      AppData.instance.unarchiveBooking(booking.id);
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${booking.customerName} restored to active list.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }

  void _viewMaterialDetail(MaterialItem mat) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.inventory_2, color: AppColors.burgundy, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                mat.name,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 450,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (mat.receiptPath != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: GestureDetector(
                      onTap: () => _viewPhoto(mat.receiptPath!),
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          Image.file(
                            File(mat.receiptPath!),
                            height: 180,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(
                                  height: 120,
                                  color: AppColors.paper,
                                  child: const Center(
                                    child: Text('Photo not available'),
                                  ),
                                ),
                          ),
                          Container(
                            margin: const EdgeInsets.all(8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.zoom_in,
                                  color: Colors.white,
                                  size: 14,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Tap to zoom',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.paper,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          const Text(
                            'Total Items',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${mat.items.isNotEmpty ? mat.items.length : mat.quantity}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        children: [
                          const Text(
                            'Overall Expense',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '₱${mat.totalExpense.toCurrency()}',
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
                if (mat.items.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'Products Breakdown',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowHeight: 36,
                      dataRowMinHeight: 36,
                      dataRowMaxHeight: 44,
                      columns: const [
                        DataColumn(
                          label: Text(
                            'Product',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        DataColumn(
                          label: Text(
                            'Qty',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                          numeric: true,
                        ),
                        DataColumn(
                          label: Text(
                            'Price',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                          numeric: true,
                        ),
                        DataColumn(
                          label: Text(
                            'Total',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                          numeric: true,
                        ),
                      ],
                      rows: mat.items
                          .map(
                            (it) => DataRow(
                              cells: [
                                DataCell(
                                  Text(
                                    it.name,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    '${it.quantity}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    '₱${it.price.toCurrency()}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    '₱${it.subtotal.toCurrency()}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.burgundy,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          FilledButton.tonalIcon(
            onPressed: () {
              Navigator.pop(ctx);
              _editMaterial(mat);
            },
            icon: const Icon(Icons.edit, size: 14),
            label: const Text('Edit'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteMaterial(AppData data, MaterialItem mat) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Colors.redAccent,
              size: 24,
            ),
            SizedBox(width: 8),
            Text('Delete Material Record?'),
          ],
        ),
        content: Text(
          'Are you sure you want to delete "${mat.name}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.muted),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () {
              data.removeMaterial(mat);
              Navigator.pop(ctx);
              if (mounted) {
                setState(() {});
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('"${mat.name}" deleted.'),
                    backgroundColor: Colors.redAccent,
                  ),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _openAddGenericRecord() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => widget.module == AppModule.materials
            ? const AddMaterialScreen()
            : _AddGenericRecordScreen(module: widget.module),
      ),
    );
    if (result == true && mounted) {
      setState(() {});
    }
  }

  // Quick dialog to record installment payment on vehicle
  void _openRecordPaymentDialog(CustomerBooking booking) {
    final amountController = TextEditingController(
      text: booking.balance.toCurrency(),
    );
    String method = 'Cash';
    final noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Record Payment - ${booking.customerName}',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: AppColors.ink,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Vehicle: ${booking.vehicleDisplay}',
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Balance: ₱${booking.balance.toCurrency()}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.burgundy,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    'Total: ₱${booking.totalAmount.toCurrency()}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Payment Amount (₱) *',
                  prefixIcon: Icon(Icons.attach_money, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Payment Method',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: method,
                decoration: const InputDecoration(
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
                items: ['Cash', 'GCash', 'Maya', 'Bank Transfer']
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setModalState(() => method = val);
                },
              ),
              const SizedBox(height: 12),
              const Text(
                'Note / Remarks',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: noteController,
                decoration: const InputDecoration(
                  hintText: 'e.g. Partial downpayment',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final pay =
                    double.tryParse(
                      amountController.text.trim().replaceAll(',', ''),
                    ) ??
                    0.0;
                if (pay > booking.balance) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Cannot record payment: Amount exceeds the remaining balance.'),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                  return;
                }
                if (pay > 0) {
                  AppData.instance.recordAdditionalPayment(
                    bookingId: booking.id,
                    paymentAmount: pay,
                    method: method,
                    note: noteController.text.trim(),
                  );
                  Navigator.pop(ctx);
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '₱${pay.toCurrency()} payment recorded for ${booking.customerName}! Remaining balance: ₱${booking.balance.toCurrency()}',
                      ),
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.burgundy,
              ),
              child: const Text('Save Payment'),
            ),
          ],
        ),
      ),
    );
  }

  void _viewPhoto(String path) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(path),
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(24),
                  child: const Text('Unable to load photo file.'),
                ),
              ),
            ),
            IconButton(
              icon: const CircleAvatar(
                backgroundColor: Colors.black54,
                child: Icon(Icons.close, color: Colors.white, size: 20),
              ),
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = _buildBody();

    if (widget.embedded) {
      return body;
    }

    return Scaffold(
      backgroundColor: AppColors.paper,
      drawer: TmdsDrawer(
        currentRoute:
            (widget.module == AppModule.customers &&
                widget.initialFilter == 'Archived')
            ? 'Archives'
            : title,
      ),
      appBar: AppBar(
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu, color: AppColors.ink),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          if (widget.module == AppModule.customers ||
              widget.module == AppModule.services)
            IconButton(
              tooltip: 'Add Customer & Service',
              icon: const Icon(Icons.person_add_alt_1),
              onPressed: _openAddCustomerAndService,
            ),
        ],
      ),
      floatingActionButton:
          (widget.module == AppModule.employees ||
              widget.module == AppModule.materials)
          ? FloatingActionButton.extended(
              onPressed: _openAddGenericRecord,
              backgroundColor: AppColors.burgundy,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: Text(switch (widget.module) {
                AppModule.employees => 'Add Employee',
                AppModule.materials => 'Add Material Record',
                _ => 'Add',
              }),
            )
          : null,
      body: body,
    );
  }

  Widget _buildBody() {
    return ListenableBuilder(
      listenable: AppData.instance,
      builder: (context, _) {
        final data = AppData.instance;
        if (widget.module == AppModule.customers ||
            widget.module == AppModule.services) {
          return _buildCustomersAndServicesView(data);
        } else if (widget.module == AppModule.employees) {
          return _buildEmployeesView(data);
        } else if (widget.module == AppModule.materials) {
          return _buildMaterialsView(data);
        } else if (widget.module == AppModule.archives) {
          return _buildArchivesView(data);
        } else {
          return _buildPaymentsView(data);
        }
      },
    );
  }

  // --- 1. CUSTOMERS & SERVICES VIEW ---
  Widget _buildCustomersAndServicesView(AppData data) {
    final query = searchController.text.trim().toLowerCase();
    final sourceList = data.activeBookings;
    final items = sourceList.where((booking) {
      final matchesSearch =
          booking.customerName.toLowerCase().contains(query) ||
          booking.vehicleDisplay.toLowerCase().contains(query) ||
          booking.services.any(
            (service) => service.name.toLowerCase().contains(query),
          );

      final matchesFilter = switch (_selectedFilter) {
        'All' => true,
        'Pending' => booking.serviceStatus == 'Pending',
        'In Progress' ||
        'In-Progress' =>
          booking.serviceStatus == 'In Progress' ||
          booking.serviceStatus == 'In-Progress' ||
          booking.serviceStatus == 'Working',
        'Completed' => booking.serviceStatus == 'Completed',
        _ => true,
      };

      return matchesSearch && matchesFilter;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: searchController,
            decoration: InputDecoration(
              hintText: 'Search customer, vehicle, service...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        searchController.clear();
                        setState(() {});
                      },
                    )
                  : null,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        SizedBox(
          width: double.infinity,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _buildFilterChip('All'),
                const SizedBox(width: 8),
                _buildFilterChip('Pending'),
                const SizedBox(width: 8),
                _buildFilterChip('In Progress'),
                const SizedBox(width: 8),
                _buildFilterChip('Completed'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: items.isEmpty
              ? const SizedBox.shrink()
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                  itemCount: items.length,
                  separatorBuilder: (_, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final booking = items[index];
                    return Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _openServiceDetails(booking),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      booking.customerName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                  ),
                                  StatusBadge(booking.serviceStatus),
                                  const SizedBox(width: 4),
                                  PopupMenuButton<String>(
                                    padding: EdgeInsets.zero,
                                    icon: const Icon(
                                      Icons.more_vert,
                                      size: 20,
                                      color: AppColors.muted,
                                    ),
                                    onSelected: (action) {
                                      if (action == 'view') {
                                        _openServiceDetails(booking);
                                      } else if (action == 'edit') {
                                        _editCustomerBooking(booking);
                                      } else if (action == 'delete') {
                                        _confirmDeleteCustomerBooking(booking);
                                      }
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                        value: 'view',
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.visibility_outlined,
                                              size: 18,
                                              color: AppColors.ink,
                                            ),
                                            SizedBox(width: 8),
                                            Text('View Details'),
                                          ],
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: 'edit',
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.edit_outlined,
                                              size: 18,
                                              color: AppColors.ink,
                                            ),
                                            SizedBox(width: 8),
                                            Text('Edit Booking'),
                                          ],
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.delete_outline,
                                              size: 18,
                                              color: Colors.redAccent,
                                            ),
                                            SizedBox(width: 8),
                                            Text(
                                              'Delete',
                                              style: TextStyle(
                                                color: Colors.redAccent,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.directions_car_outlined,
                                    size: 15,
                                    color: AppColors.muted,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      '${booking.vehicleDisplay} • ${_formatDate(booking.createdAt)}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.muted,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    '₱${booking.totalAmount.toCurrency()}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.burgundy,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 18),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: booking.services
                                    .map(
                                      (service) => Chip(
                                        label: Text(
                                          '${service.name} (${service.assignedEmployee.isNotEmpty ? service.assignedEmployee : "Unassigned"})',
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                        padding: EdgeInsets.zero,
                                        visualDensity: VisualDensity.compact,
                                        backgroundColor: AppColors.paper,
                                        side: const BorderSide(
                                          color: AppColors.border,
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Text(
                                    'Paid: ₱${booking.actualAmountPaid.toCurrency()} • Bal: ₱${booking.balance.toCurrency()}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: booking.balance <= 0
                                          ? AppColors.success
                                          : AppColors.burgundy,
                                    ),
                                  ),
                                  const Spacer(),
                                  if (booking.serviceStatus == 'Working') ...[
                                    FilledButton.tonalIcon(
                                      onPressed: () =>
                                          _changeCustomerServiceStatus(
                                            booking,
                                            'Completed',
                                          ),
                                      icon: const Icon(
                                        Icons.check_circle_outline,
                                        size: 14,
                                      ),
                                      label: const Text(
                                        'Complete',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      style: FilledButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 0,
                                        ),
                                        minimumSize: const Size(0, 30),
                                      ),
                                    ),
                                  ] else if (booking.serviceStatus == 'Completed' && booking.paymentStatus == 'Paid') ...[
                                    OutlinedButton.icon(
                                      onPressed: () =>
                                          _archiveCustomerBooking(booking),
                                      icon: const Icon(
                                        Icons.archive_outlined,
                                        size: 14,
                                      ),
                                      label: const Text(
                                        'Archive',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.muted,
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 0,
                                        ),
                                        minimumSize: const Size(0, 30),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _selectedFilter == label;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _selectedFilter = label),
      selectedColor: AppColors.burgundyLight,
      labelStyle: TextStyle(
        color: isSelected ? AppColors.burgundy : AppColors.ink,
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
      ),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? AppColors.burgundy : AppColors.border,
        ),
      ),
    );
  }

  // --- 2. PAYMENTS VIEW ---
  Widget _buildPaymentsView(AppData data) {
    final filtered = data.activeBookings.where((b) {
      if (_paymentFilter == 'All') return true;
      if (_paymentFilter == 'Paid') return b.paymentStatus == 'Paid';
      if (_paymentFilter == 'Partial') return b.paymentStatus == 'Partial';
      if (_paymentFilter == 'Unpaid') return b.paymentStatus == 'Unpaid';
      return true;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: SizedBox(
            width: double.infinity,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _buildPaymentFilterChip('All'),
                  const SizedBox(width: 8),
                  _buildPaymentFilterChip('Paid'),
                  const SizedBox(width: 8),
                  _buildPaymentFilterChip('Partial'),
                  const SizedBox(width: 8),
                  _buildPaymentFilterChip('Unpaid'),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('No payments found'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                  itemCount: filtered.length,
                  separatorBuilder: (_, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final booking = filtered[index];
                    return Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor:
                                      booking.paymentStatus == 'Paid'
                                      ? AppColors.success.withValues(
                                          alpha: 0.15,
                                        )
                                      : AppColors.burgundyLight,
                                  child: Icon(
                                    Icons.payments_outlined,
                                    size: 20,
                                    color: booking.paymentStatus == 'Paid'
                                        ? AppColors.success
                                        : AppColors.burgundy,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        booking.customerName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                        ),
                                      ),
                                      Text(
                                        '${booking.vehicleDisplay} • ${_formatDate(booking.createdAt)}',
                                        style: const TextStyle(
                                          color: AppColors.muted,
                                          fontSize: 12,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    StatusBadge(booking.paymentStatus),
                                    if (booking.balance > 0)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          'Due: ₱${booking.balance.toCurrency()}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.burgundy,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                            const Divider(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Paid: ₱${booking.actualAmountPaid.toCurrency()} / ₱${booking.totalAmount.toCurrency()}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: booking.balance <= 0
                                        ? AppColors.success
                                        : AppColors.ink,
                                  ),
                                ),
                                if (booking.balance > 0)
                                  Text(
                                    'Bal: ₱${booking.balance.toCurrency()}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.burgundy,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                if (booking.balance > 0) ...[
                                  Expanded(
                                    flex: 3,
                                    child: FilledButton.tonalIcon(
                                      onPressed: () =>
                                          _openRecordPaymentDialog(booking),
                                      icon: const Icon(Icons.payment, size: 14),
                                      label: const Text(
                                        'Record Pay',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      style: FilledButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 0,
                                        ),
                                        minimumSize: const Size(0, 32),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Expanded(
                                  flex: 2,
                                  child: OutlinedButton.icon(
                                    onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            ReceiptScreen(booking: booking),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.receipt_long_outlined,
                                      size: 14,
                                    ),
                                    label: const Text(
                                      'Receipt',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 0,
                                      ),
                                      minimumSize: const Size(0, 32),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  flex: 2,
                                  child: OutlinedButton.icon(
                                    onPressed: () =>
                                        _confirmArchiveFromPayment(booking),
                                    icon: const Icon(
                                      Icons.archive_outlined,
                                      size: 14,
                                    ),
                                    label: const Text(
                                      'Archive',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.muted,
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 0,
                                      ),
                                      minimumSize: const Size(0, 32),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildPaymentFilterChip(String label) {
    final isSelected = _paymentFilter == label;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _paymentFilter = label),
      selectedColor: AppColors.burgundyLight,
      labelStyle: TextStyle(
        color: isSelected ? AppColors.burgundy : AppColors.ink,
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
      ),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? AppColors.burgundy : AppColors.border,
        ),
      ),
    );
  }

  // --- 3. EMPLOYEES VIEW ---
  Widget _buildEmployeesView(AppData data) {
    final employees = data.employees
        .where(
          (employee) =>
              _employeeRoleFilter == 'All roles' ||
              employee.role == _employeeRoleFilter,
        )
        .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: DropdownButtonFormField<String>(
            initialValue: _employeeRoleFilter,
            decoration: const InputDecoration(
              labelText: 'Filter employee type (Painter, Detailer, etc.)',
              prefixIcon: Icon(Icons.filter_list_outlined),
            ),
            items:
                [
                      'All roles',
                      ...data.employees
                          .map((employee) => employee.role)
                          .toSet(),
                    ]
                    .map(
                      (role) =>
                          DropdownMenuItem(value: role, child: Text(role)),
                    )
                    .toList(),
            onChanged: (value) =>
                setState(() => _employeeRoleFilter = value ?? 'All roles'),
          ),
        ),
        Expanded(
          child: employees.isEmpty
              ? const Center(child: Text('No employees found'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                  itemCount: employees.length,
                  separatorBuilder: (_, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final emp = employees[index];
                    final activeJobs = data.getEmployeeActiveServices(emp.name);
                    final completedJobs = data.getEmployeeCompletedServices(
                      emp.name,
                    );
                    final totalEarnings = data.getEmployeeTotalCommission(
                      emp.name,
                    );
                    final unpaid = data.getEmployeeUnpaidCommission(emp.name);
                    final paid = data.getEmployeePaidCommission(emp.name);
                    final historyCount = data
                        .getEmployeePayoutHistory(emp.name)
                        .length;

                    return Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      child: ExpansionTile(
                        shape: const Border(),
                        leading: CircleAvatar(
                          backgroundColor: AppColors.burgundyLight,
                          child: const Icon(
                            Icons.person,
                            color: AppColors.burgundy,
                          ),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                emp.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (unpaid > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.burgundy.withValues(
                                    alpha: 0.1,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'Unpaid: ₱${unpaid.toCurrency()}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.burgundy,
                                  ),
                                ),
                              )
                            else if (totalEarnings > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.success.withValues(
                                    alpha: 0.1,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'All Paid Up',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.success,
                                  ),
                                ),
                              )
                            else
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.grey.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'No Jobs Yet',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.grey,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${emp.role} • ${emp.phone}',
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 8),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _metricBox(
                                    'Earnings',
                                    '₱${totalEarnings.toCurrency()}',
                                    AppColors.ink,
                                  ),
                                  const SizedBox(width: 8),
                                  _metricBox(
                                    'Unpaid',
                                    '₱${unpaid.toCurrency()}',
                                    AppColors.burgundy,
                                  ),
                                  const SizedBox(width: 8),
                                  _metricBox(
                                    'CA Bal',
                                    '₱${emp.cashAdvanceBalance.toCurrency()}',
                                    AppColors.warning,
                                  ),
                                  const SizedBox(width: 8),
                                  _metricBox(
                                    'Paid',
                                    '₱${paid.toCurrency()}',
                                    AppColors.success,
                                  ),
                                  const SizedBox(width: 8),
                                  _metricBox(
                                    'Active',
                                    '${activeJobs.length}',
                                    AppColors.ink,
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton.icon(
                                    onPressed: () =>
                                        _openAddCashAdvanceDialog(emp),
                                    icon: const Icon(
                                      Icons.currency_exchange,
                                      size: 14,
                                    ),
                                    label: const Text(
                                      'Give Advance',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.ink,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 0,
                                      ),
                                      minimumSize: const Size(0, 36),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton.icon(
                                    onPressed: () => _openRecordPayoutDialog(
                                      emp,
                                      unpaid,
                                      data.getAllUnpaidEmployeeServices(emp.name),
                                    ),
                                    icon: const Icon(
                                      Icons.payments_outlined,
                                      size: 14,
                                    ),
                                    label: const Text(
                                      'Record Payment',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.burgundy,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 0,
                                      ),
                                      minimumSize: const Size(0, 36),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton.icon(
                                    onPressed: () =>
                                        _openEmployeePaymentHistoryDialog(emp),
                                    icon: const Icon(
                                      Icons.receipt_long,
                                      size: 14,
                                    ),
                                    label: Text(
                                      'View Records ($historyCount)',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.burgundy,
                                      side: const BorderSide(
                                        color: AppColors.burgundy,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 0,
                                      ),
                                      minimumSize: const Size(0, 36),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        children: [
                          const Divider(height: 1),
                          if (activeJobs.isEmpty && completedJobs.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text(
                                'No jobs assigned yet',
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 13,
                                ),
                              ),
                            )
                          else ...[
                            if (activeJobs.isNotEmpty) ...[
                              const Padding(
                                padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                                child: Text(
                                  'Active Jobs (Tap status to edit/pay)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                              ...activeJobs.map(
                                (job) =>
                                    _buildJobItem(job.booking, job.service),
                              ),
                            ],
                            if (completedJobs.isNotEmpty) ...[
                              const Padding(
                                padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                                child: Text(
                                  'Completed Jobs (Tap status to edit/pay)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                              ...completedJobs.map(
                                (job) =>
                                    _buildJobItem(job.booking, job.service),
                              ),
                            ],
                          ],
                          const Divider(height: 16),
                          _buildPayoutHistorySection(data, emp),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  onPressed: () => _editEmployee(emp),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Edit Employee'),
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.ink,
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: () =>
                                      _confirmDeleteEmployee(data, emp),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 16,
                                  ),
                                  label: const Text('Delete'),
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.redAccent,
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
        ),
      ],
    );
  }

  // Dialog to record an advance payment (Worker wants advance even before work is finished)
  void _openAddCashAdvanceDialog(Employee emp) {
    final activeJobs = AppData.instance.getEmployeeActiveServices(emp.name);
    final amtController = TextEditingController();
    final noteController = TextEditingController();
    final refController = TextEditingController();
    DateTime advanceDate = DateTime.now();
    String selectedMethod = 'Cash';
    String? selectedJob;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                const Icon(
                  Icons.currency_exchange,
                  color: AppColors.burgundy,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Advance Payment: ${emp.name}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 400,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Record an advance payment requested by ${emp.name}, even before work is finished.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Amount Given
                    TextFormField(
                      controller: amtController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Advance Amount Given (₱) *',
                        hintText: 'e.g. 500',
                        prefixIcon: Icon(Icons.attach_money, size: 20),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Secure Payment Date Picker
                    const Text(
                      'Payment Date (Secured)',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: advanceDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now().add(
                            const Duration(days: 365),
                          ),
                          builder: (context, child) => Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: const ColorScheme.light(
                                primary: AppColors.burgundy,
                              ),
                            ),
                            child: child!,
                          ),
                        );
                        if (picked != null) {
                          setModalState(() {
                            advanceDate = DateTime(
                              picked.year,
                              picked.month,
                              picked.day,
                              advanceDate.hour,
                              advanceDate.minute,
                            );
                          });
                        }
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(8),
                          color: AppColors.paper,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.calendar_month,
                                  size: 18,
                                  color: AppColors.burgundy,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _formatDate(advanceDate),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                            const Text(
                              'Change Date',
                              style: TextStyle(
                                color: AppColors.burgundy,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Ongoing / Active Job Association
                    if (activeJobs.isNotEmpty) ...[
                      const Text(
                        'Link to Ongoing Job (Optional)',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String?>(
                        initialValue: selectedJob,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: null,
                            child: Text(
                              'General Advance (Not linked to single job)',
                            ),
                          ),
                          ...activeJobs.map(
                            (j) => DropdownMenuItem(
                              value:
                                  '${j.service.name} (${j.booking.customerName})',
                              child: Text(
                                '${j.service.name} - ${j.booking.customerName}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                          ),
                        ],
                        onChanged: (val) =>
                            setModalState(() => selectedJob = val),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Payment Method
                    const Text(
                      'Payment Method',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: selectedMethod,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      items: ['Cash', 'GCash', 'Maya', 'Bank Transfer']
                          .map(
                            (m) => DropdownMenuItem(value: m, child: Text(m)),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedMethod = val);
                        }
                      },
                    ),
                    const SizedBox(height: 14),

                    // Reference Number
                    TextField(
                      controller: refController,
                      decoration: const InputDecoration(
                        labelText: 'Reference Number (Optional)',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Notes / Reason
                    TextFormField(
                      controller: noteController,
                      decoration: const InputDecoration(
                        labelText: 'Reason / Note (optional)',
                        hintText: 'e.g. Worker requested advance for personal emergency',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: AppColors.muted),
                ),
              ),
              FilledButton(
                onPressed: () {
                  final amt =
                      double.tryParse(
                        amtController.text.trim().replaceAll(',', ''),
                      ) ??
                      0.0;
                  if (amt <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Please enter a valid amount greater than 0',
                        ),
                        backgroundColor: Colors.redAccent,
                      ),
                    );
                    return;
                  }
                  AppData.instance.addEmployeeCashAdvance(
                    emp.name,
                    amt,
                    date: advanceDate,
                    paymentMethod: selectedMethod,
                    referenceNumber: refController.text.trim(),
                    notes: noteController.text.trim(),
                    relatedJobName: selectedJob,
                  );
                  Navigator.pop(ctx);
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Advance of ₱${amt.toCurrency()} recorded for ${emp.name} on ${_formatDateShort(advanceDate)}',
                      ),
                      backgroundColor: AppColors.success,
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.burgundy,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Record Advance'),
              ),
            ],
          );
        },
      ),
    );
  }

  // Dialog to record commission payout (can manually put how much was given and secure dates)
  void _openRecordPayoutDialog(
    Employee emp,
    double unpaidTotal,
    List<({CustomerBooking booking, ServiceItem service})> allJobs,
  ) {
    final unpaidJobs = allJobs.where((j) => !j.service.commissionPaid).toList();
    final selectedJobIds = unpaidJobs
        .map((j) => '${j.booking.id}_${j.service.id}')
        .toSet();

    double calculateSelectedTotal() {
      double sum = 0;
      for (final j in unpaidJobs) {
        if (selectedJobIds.contains('${j.booking.id}_${j.service.id}')) {
          sum += j.service.employeeShare;
        }
      }
      return sum;
    }

    double currentSubtotal = calculateSelectedTotal();
    bool deductCA = emp.cashAdvanceBalance > 0;
    double maxDeductibleCA = emp.cashAdvanceBalance > currentSubtotal
        ? currentSubtotal
        : emp.cashAdvanceBalance;
    double initialPayout = deductCA
        ? currentSubtotal - maxDeductibleCA
        : currentSubtotal;

    String selectedMethod = 'Cash';
    final refController = TextEditingController();
    final noteController = TextEditingController();
    final amountGivenController = TextEditingController(
      text: initialPayout > 0 ? initialPayout.toCurrency() : '0',
    );
    DateTime paymentDate = DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final curJobsTotal = calculateSelectedTotal();
          final curMaxDeductible = emp.cashAdvanceBalance > curJobsTotal
              ? curJobsTotal
              : emp.cashAdvanceBalance;
          final suggestedPayout = deductCA
              ? curJobsTotal - curMaxDeductible
              : curJobsTotal;

          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Record Payment',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Paying ${emp.name} (Unpaid Comm: ₱${unpaidTotal.toCurrency()})',
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ],
            ),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Manual Amount Given input
                    TextFormField(
                      controller: amountGivenController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Amount Given / Paid (₱) *',
                        hintText: 'Manually put how much you gave',
                        prefixIcon: const Icon(Icons.payments, size: 20),
                        suffixText:
                            'Suggested: ₱${suggestedPayout.toCurrency()}',
                        suffixStyle: const TextStyle(
                          fontSize: 11,
                          color: AppColors.muted,
                        ),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Secure Payment Date
                    const Text(
                      'Payment Date (Secured)',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: paymentDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now().add(
                            const Duration(days: 365),
                          ),
                          builder: (context, child) => Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: const ColorScheme.light(
                                primary: AppColors.burgundy,
                              ),
                            ),
                            child: child!,
                          ),
                        );
                        if (picked != null) {
                          setModalState(() {
                            paymentDate = DateTime(
                              picked.year,
                              picked.month,
                              picked.day,
                              paymentDate.hour,
                              paymentDate.minute,
                            );
                          });
                        }
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(8),
                          color: AppColors.paper,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.calendar_month,
                                  size: 18,
                                  color: AppColors.burgundy,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _formatDate(paymentDate),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                            const Text(
                              'Change Date',
                              style: TextStyle(
                                color: AppColors.burgundy,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Cash Advance Deduction if applicable
                    if (emp.cashAdvanceBalance > 0) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.warning.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Outstanding CA: ₱${emp.cashAdvanceBalance.toCurrency()}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            CheckboxListTile(
                              value: deductCA,
                              onChanged: (val) {
                                setModalState(() {
                                  deductCA = val ?? false;
                                  final newSug = deductCA
                                      ? curJobsTotal - curMaxDeductible
                                      : curJobsTotal;
                                  amountGivenController.text = newSug
                                      .toCurrency();
                                });
                              },
                              title: const Text(
                                'Deduct CA from this payout',
                                style: TextStyle(fontSize: 13),
                              ),
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                            ),
                            if (deductCA)
                              Text(
                                'Deducting: ₱${curMaxDeductible.toCurrency()} from CA',
                                style: const TextStyle(
                                  color: AppColors.burgundy,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Payment Method
                    const Text(
                      'Payment Method',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: selectedMethod,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      items: ['Cash', 'GCash', 'Maya', 'Bank Transfer']
                          .map(
                            (m) => DropdownMenuItem(value: m, child: Text(m)),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedMethod = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: refController,
                      decoration: const InputDecoration(
                        labelText: 'Reference Number (Optional)',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: noteController,
                      decoration: const InputDecoration(
                        labelText: 'Note / Memo (Optional)',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Jobs selection (if unpaid jobs exist)
                    if (unpaidJobs.isNotEmpty) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Select Jobs Covered:',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: AppColors.ink,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setModalState(() {
                                if (selectedJobIds.length ==
                                    unpaidJobs.length) {
                                  selectedJobIds.clear();
                                } else {
                                  selectedJobIds.addAll(
                                    unpaidJobs.map(
                                      (j) => '${j.booking.id}_${j.service.id}',
                                    ),
                                  );
                                }
                                final newTotal = calculateSelectedTotal();
                                final newDed = emp.cashAdvanceBalance > newTotal
                                    ? newTotal
                                    : emp.cashAdvanceBalance;
                                final newSug = deductCA
                                    ? newTotal - newDed
                                    : newTotal;
                                amountGivenController.text = newSug
                                    .toCurrency();
                              });
                            },
                            child: Text(
                              selectedJobIds.length == unpaidJobs.length
                                  ? 'Deselect All'
                                  : 'Select All',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.burgundy,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Container(
                        constraints: const BoxConstraints(maxHeight: 160),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: unpaidJobs.length,
                          itemBuilder: (context, i) {
                            final job = unpaidJobs[i];
                            final key = '${job.booking.id}_${job.service.id}';
                            final isChecked = selectedJobIds.contains(key);
                            return CheckboxListTile(
                              dense: true,
                              value: isChecked,
                              title: Text(
                                job.service.name,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${job.booking.customerName} • ${job.booking.vehicleDisplay}',
                                style: const TextStyle(fontSize: 11),
                              ),
                              secondary: Text(
                                '₱${job.service.employeeShare.toCurrency()}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.burgundy,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              onChanged: (val) {
                                setModalState(() {
                                  if (val == true) {
                                    selectedJobIds.add(key);
                                  } else {
                                    selectedJobIds.remove(key);
                                  }
                                  final newTotal = calculateSelectedTotal();
                                  final newDed =
                                      emp.cashAdvanceBalance > newTotal
                                      ? newTotal
                                      : emp.cashAdvanceBalance;
                                  final newSug = deductCA
                                      ? newTotal - newDed
                                      : newTotal;
                                  amountGivenController.text = newSug
                                      .toCurrency();
                                });
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: AppColors.muted),
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.burgundy,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  final manualAmt =
                      double.tryParse(
                        amountGivenController.text.trim().replaceAll(',', ''),
                      ) ??
                      0.0;
                  if (manualAmt <= 0 && selectedJobIds.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Please enter an amount or select jobs to pay',
                        ),
                        backgroundColor: Colors.redAccent,
                      ),
                    );
                    return;
                  }

                  final coveredJobs = unpaidJobs
                      .where(
                        (j) => selectedJobIds.contains(
                          '${j.booking.id}_${j.service.id}',
                        ),
                      )
                      .toList();
                  final items = coveredJobs
                      .map(
                        (j) => (
                          bookingId: j.booking.id,
                          serviceId: j.service.id,
                          serviceName: '${j.service.name} • ${j.booking.customerName} (${j.booking.vehicleDisplay})',
                        ),
                      )
                      .toList();

                  AppData.instance.recordEmployeePayout(
                    employeeName: emp.name,
                    amount: manualAmt,
                    date: paymentDate,
                    paymentMethod: selectedMethod,
                    deductedCA: deductCA ? curMaxDeductible : 0.0,
                    referenceNumber: refController.text.trim(),
                    notes: noteController.text.trim().isNotEmpty
                        ? noteController.text.trim()
                        : (items.isNotEmpty
                              ? 'Payout for ${items.length} job(s)'
                              : 'Direct payment to employee'),
                    paidItems: items,
                  );

                  Navigator.pop(ctx);
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Payment of ₱${manualAmt.toCurrency()} recorded for ${emp.name} on ${_formatDateShort(paymentDate)}',
                      ),
                      backgroundColor: AppColors.success,
                    ),
                  );
                },
                child: const Text('Confirm Payment'),
              ),
            ],
          );
        },
      ),
    );
  }

  // Dedicated dialog to view all cash advances given to an employee
  void _openEmployeePaymentHistoryDialog(Employee emp) {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final data = AppData.instance;
          // Only show non-archived cash advances
          final advances = data
              .getEmployeePayoutHistory(emp.name)
              .where((p) => p.isAdvance && !p.isArchived)
              .toList();

          final totalAdvances = advances.fold<double>(0, (sum, p) => sum + p.amount);

          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                const Icon(
                  Icons.currency_exchange,
                  color: AppColors.burgundy,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Cash Advance Records: ${emp.name}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 500,
              height: 460,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Summary Banner
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.paper,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _metricBox(
                          'Total CA Given',
                          '₱${totalAdvances.toCurrency()}',
                          AppColors.warning,
                        ),
                        _metricBox(
                          'CA Balance',
                          '₱${emp.cashAdvanceBalance.toCurrency()}',
                          const Color(0xffb45309),
                        ),
                        _metricBox(
                          'Active Advances',
                          '${advances.length}',
                          AppColors.ink,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // History List
                  Expanded(
                    child: advances.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.currency_exchange,
                                  size: 40,
                                  color: AppColors.muted,
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'No active cash advances.',
                                  style: TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            itemCount: advances.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 6),
                            itemBuilder: (context, i) {
                              final p = advances[i];
                              return _buildHistoryItem(data, p);
                            },
                          ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  _openAddCashAdvanceDialog(emp);
                },
                icon: const Icon(Icons.currency_exchange, size: 16),
                label: const Text('+ Give Advance'),
                style: TextButton.styleFrom(foregroundColor: AppColors.ink),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(
                  'Close',
                  style: TextStyle(color: AppColors.muted),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // Dialog to edit individual job commission and pay status
  void _openEditJobPayStatusDialog(
    CustomerBooking booking,
    ServiceItem service,
  ) {
    final wasPaid = service.commissionPaid;
    bool isPaid = service.commissionPaid;
    final shareController = TextEditingController(
      text: service.employeeShare.toCurrency(),
    );

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Icon(
                  isPaid ? Icons.check_circle : Icons.pending_actions,
                  color: isPaid ? AppColors.success : AppColors.burgundy,
                  size: 22,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Edit Job Pay Status',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 360,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${service.name} • ${booking.customerName}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    'Vehicle: ${booking.vehicleDisplay}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Pay Status Toggle
                  const Text(
                    'Payment Status to Worker',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => setModalState(() => isPaid = false),
                          icon: Icon(
                            isPaid
                                ? Icons.radio_button_unchecked
                                : Icons.radio_button_checked,
                            color: !isPaid
                                ? AppColors.burgundy
                                : AppColors.muted,
                            size: 18,
                          ),
                          label: Text(
                            'Unpaid',
                            style: TextStyle(
                              color: !isPaid
                                  ? AppColors.burgundy
                                  : AppColors.muted,
                              fontWeight: !isPaid
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: !isPaid
                                  ? AppColors.burgundy
                                  : AppColors.border,
                              width: !isPaid ? 1.5 : 1,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => setModalState(() => isPaid = true),
                          icon: Icon(
                            isPaid
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            color: isPaid ? AppColors.success : AppColors.muted,
                            size: 18,
                          ),
                          label: Text(
                            'Paid',
                            style: TextStyle(
                              color: isPaid
                                  ? AppColors.success
                                  : AppColors.muted,
                              fontWeight: isPaid
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: isPaid
                                  ? AppColors.success
                                  : AppColors.border,
                              width: isPaid ? 1.5 : 1,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Commission share input
                  TextFormField(
                    controller: shareController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Worker Commission Share (₱) *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: AppColors.muted),
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.burgundy,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  final newShare =
                      double.tryParse(
                        shareController.text.trim().replaceAll(',', ''),
                      ) ??
                      service.employeeShare;

                  if (!wasPaid && isPaid) {
                    AppData.instance.recordEmployeePayout(
                      employeeName: service.assignedEmployee,
                      amount: newShare,
                      paymentMethod: 'Cash',
                      paidItems: [
                        (
                          bookingId: booking.id,
                          serviceId: service.id,
                          serviceName: '${service.name} • ${booking.customerName} (${booking.vehicleDisplay})'
                        )
                      ],
                    );
                  } else {
                    AppData.instance.updateServiceCommission(
                      bookingId: booking.id,
                      serviceId: service.id,
                      employeeShare: newShare,
                      isPaid: isPaid,
                    );
                    if (isPaid) {
                      AppData.instance.autoArchiveForEmployeePaid(booking.id);
                    }
                  }
                  Navigator.pop(ctx);
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Updated "${service.name}" pay status to ${isPaid ? "PAID ✓" : "UNPAID"} (₱${newShare.toCurrency()})',
                      ),
                      backgroundColor: isPaid
                          ? AppColors.success
                          : AppColors.burgundy,
                    ),
                  );
                },
                child: const Text('Save Pay Status'),
              ),
            ],
          );
        },
      ),
    );
  }


  Widget _buildPayoutHistorySection(AppData data, Employee emp) {
    // Show only active (non-archived) cash advances
    final advances = data
        .getEmployeePayoutHistory(emp.name)
        .where((p) => p.isAdvance && !p.isArchived)
        .toList();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.currency_exchange, size: 16, color: AppColors.ink),
                  SizedBox(width: 6),
                  Text(
                    'Cash Advance Records',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => _openEmployeePaymentHistoryDialog(emp),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  minimumSize: Size.zero,
                ),
                child: Text(
                  'Full View (${advances.length})',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.burgundy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (advances.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.paper,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: const Text(
                'No active cash advances.',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            )
          else
            ...advances.map((p) => _buildHistoryItem(data, p)),
        ],
      ),
    );
  }

  Widget _buildHistoryItem(AppData data, EmployeePayout p) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              'Advance',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: Color(0xffb45309),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '₱${p.amount.toCurrency()} • ${p.paymentMethod}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      _formatDate(p.date),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                if (p.notes.isNotEmpty || p.paidServiceNames.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    p.notes.isNotEmpty
                        ? p.notes
                        : p.paidServiceNames.join(', '),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.muted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          // Archive button for cash advances
          IconButton(
            icon: const Icon(
              Icons.archive_outlined,
              size: 16,
              color: Colors.blueGrey,
            ),
            tooltip: 'Archive this cash advance',
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(),
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Archive Cash Advance'),
                  content: Text(
                    'Are you sure you want to archive this ₱${p.amount.toCurrency()} cash advance? It will be moved to Archives → Employees Pays.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.blueGrey,
                      ),
                      onPressed: () {
                        data.archiveEmployeePayout(p.id);
                        Navigator.pop(ctx);
                        setState(() {});
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Cash advance of ₱${p.amount.toCurrency()} archived.',
                            ),
                            backgroundColor: Colors.blueGrey,
                          ),
                        );
                      },
                      child: const Text('Archive'),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(
              Icons.delete_outline,
              size: 16,
              color: Colors.redAccent,
            ),
            tooltip: 'Delete cash advance record',
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(),
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete Cash Advance'),
                  content: Text(
                    'Are you sure you want to delete this ₱${p.amount.toCurrency()} cash advance record? The CA balance will be adjusted.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                      ),
                      onPressed: () {
                        data.deleteEmployeePayout(p.id);
                        Navigator.pop(ctx);
                        setState(() {});
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Cash advance record deleted'),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      },
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _confirmDeleteEmployee(AppData data, Employee emp) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Employee'),
        content: Text('Are you sure you want to remove ${emp.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () {
              data.removeEmployee(emp);
              Navigator.pop(ctx);
              setState(() {});
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${emp.name} removed'),
                  backgroundColor: Colors.redAccent,
                ),
              );
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Widget _buildJobItem(CustomerBooking booking, ServiceItem service) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.paper,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    booking.customerName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    '${service.name} • ${booking.vehicleDisplay}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₱${service.employeeShare.toCurrency()}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppColors.burgundy,
                  ),
                ),
                const SizedBox(height: 4),
                InkWell(
                  onTap: () => _openEditJobPayStatusDialog(booking, service),
                  borderRadius: BorderRadius.circular(4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: service.commissionPaid
                          ? AppColors.success.withValues(alpha: 0.12)
                          : AppColors.burgundy.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: service.commissionPaid
                            ? AppColors.success
                            : AppColors.burgundy,
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          service.commissionPaid
                              ? Icons.check_circle
                              : Icons.pending_outlined,
                          size: 11,
                          color: service.commissionPaid
                              ? AppColors.success
                              : AppColors.burgundy,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          service.commissionPaid
                              ? 'Paid (Edit)'
                              : 'Unpaid (Pay)',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: service.commissionPaid
                                ? AppColors.success
                                : AppColors.burgundy,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricBox(String label, String value, Color valueColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              color: valueColor,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  // --- 4. MATERIAL RECORDS VIEW (Renamed from Materials Inventory) ---
  Widget _buildMaterialsView(AppData data) {
    if (data.materials.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.inventory_2_outlined,
              size: 48,
              color: AppColors.muted,
            ),
            const SizedBox(height: 8),
            const Text(
              'No material records yet.\nTap "+ Add Material Record" to add items.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
      itemCount: data.materials.length,
      separatorBuilder: (_, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final mat = data.materials[index];
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.border),
          ),
          child: ListTile(
            onTap: () => _viewMaterialDetail(mat),
            leading: mat.receiptPath != null
                ? GestureDetector(
                    onTap: () => _viewPhoto(mat.receiptPath!),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        File(mat.receiptPath!),
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            CircleAvatar(
                              backgroundColor: AppColors.burgundyLight,
                              child: const Icon(
                                Icons.inventory_2,
                                color: AppColors.burgundy,
                              ),
                            ),
                      ),
                    ),
                  )
                : CircleAvatar(
                    backgroundColor: AppColors.burgundyLight,
                    child: const Icon(
                      Icons.inventory_2,
                      color: AppColors.burgundy,
                    ),
                  ),
            title: Text(
              mat.name,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              'Items: ${mat.items.isNotEmpty ? mat.items.length : mat.quantity} • Overall: ₱${mat.totalExpense.toCurrency()}\n'
              '${mat.receiptPath != null ? '📷 Photo attached (tap to view)' : 'No photo'}',
            ),
            isThreeLine: true,
            trailing: PopupMenuButton<String>(
              onSelected: (action) {
                if (action == 'view') {
                  _viewMaterialDetail(mat);
                } else if (action == 'edit') {
                  _editMaterial(mat);
                } else if (action == 'delete') {
                  _confirmDeleteMaterial(data, mat);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'view',
                  child: Row(
                    children: [
                      Icon(
                        Icons.visibility_outlined,
                        size: 18,
                        color: AppColors.ink,
                      ),
                      SizedBox(width: 8),
                      Text('View'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18, color: AppColors.ink),
                      SizedBox(width: 8),
                      Text('Edit'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: Colors.redAccent,
                      ),
                      SizedBox(width: 8),
                      Text('Delete', style: TextStyle(color: Colors.redAccent)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildArchivesView(AppData data) {
    final query = searchController.text.trim().toLowerCase();
    final now = DateTime.now();

    // Show commission payouts (always archived) + manually archived cash advances
    final payoutItems = data.employeePayouts.where((payout) {
      // Only show: commission payouts, OR advances that were manually archived
      if (payout.isAdvance && !payout.isArchived) return false;

      final matchesSearch = payout.employeeName.toLowerCase().contains(query) ||
          payout.paidServiceNames.any((name) => name.toLowerCase().contains(query));

      final dt = payout.date;
      bool matchesDate = true;
      if (_archiveDateRange != null) {
        final start = _archiveDateRange!.start;
        final end = _archiveDateRange!.end.add(const Duration(days: 1));
        matchesDate = dt.isAfter(start) && dt.isBefore(end);
      } else {
        matchesDate = switch (_archiveDateFilter) {
          'Today' =>
            dt.year == now.year && dt.month == now.month && dt.day == now.day,
          'This Week' =>
            now.difference(dt).inDays <= 7 &&
                dt.isBefore(now.add(const Duration(days: 1))),
          'This Month' => dt.year == now.year && dt.month == now.month,
          _ => true,
        };
      }
      return matchesSearch && matchesDate;
    }).toList();


    final items = data.archivedBookings.where((booking) {
      final matchesSearch =
          booking.customerName.toLowerCase().contains(query) ||
          booking.vehicleDisplay.toLowerCase().contains(query) ||
          booking.plateNumber.toLowerCase().contains(query) ||
          booking.services.any(
            (service) => service.name.toLowerCase().contains(query),
          );

      final dt = booking.completedAt ?? booking.createdAt;
      bool matchesDate = true;
      if (_archiveDateRange != null) {
        final start = _archiveDateRange!.start;
        final end = _archiveDateRange!.end.add(const Duration(days: 1));
        matchesDate = dt.isAfter(start) && dt.isBefore(end);
      } else {
        matchesDate = switch (_archiveDateFilter) {
          'Today' =>
            dt.year == now.year && dt.month == now.month && dt.day == now.day,
          'This Week' =>
            now.difference(dt).inDays <= 7 &&
                dt.isBefore(now.add(const Duration(days: 1))),
          'This Month' => dt.year == now.year && dt.month == now.month,
          _ => true,
        };
      }

      return matchesSearch && matchesDate;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: searchController,
            decoration: InputDecoration(
              hintText: 'Search archived customer, vehicle, service...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        searchController.clear();
                        setState(() {});
                      },
                    )
                  : null,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        SizedBox(
          width: double.infinity,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _buildArchiveCategoryFilterChip('Customer & Services'),
                const SizedBox(width: 8),
                _buildArchiveCategoryFilterChip('Payments'),
                const SizedBox(width: 8),
                _buildArchiveCategoryFilterChip('Employees Pays'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _buildArchiveDateFilterChip('All'),
                const SizedBox(width: 8),
                _buildArchiveDateFilterChip('Today'),
                const SizedBox(width: 8),
                _buildArchiveDateFilterChip('This Week'),
                const SizedBox(width: 8),
                _buildArchiveDateFilterChip('This Month'),
                const SizedBox(width: 8),
                if (_archiveDateRange != null)
                  _buildArchiveDateFilterChip('Custom'),
                IconButton(
                  icon: const Icon(Icons.date_range, color: AppColors.burgundy),
                  onPressed: () async {
                    final range = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                      initialDateRange: _archiveDateRange,
                      builder: (context, child) {
                        return Theme(
                          data: Theme.of(context).copyWith(
                            colorScheme: const ColorScheme.light(
                              primary: AppColors.burgundy,
                              onPrimary: Colors.white,
                              onSurface: AppColors.ink,
                            ),
                          ),
                          child: child!,
                        );
                      },
                    );
                    if (range != null) {
                      setState(() {
                        _archiveDateRange = range;
                        _archiveDateFilter = 'Custom';
                      });
                    }
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: (_archiveCategoryFilter == 'Employees Pays' ? payoutItems.isEmpty : items.isEmpty)
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.archive_outlined,
                        size: 48,
                        color: AppColors.muted,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _archiveDateFilter == 'All'
                            ? 'No archived records yet'
                            : 'No archived records for $_archiveDateFilter',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                  itemCount: _archiveCategoryFilter == 'Employees Pays' ? payoutItems.length : items.length,
                  separatorBuilder: (_, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    if (_archiveCategoryFilter == 'Employees Pays') {
                      final payout = payoutItems[index];
                      final isArchivedAdvance = payout.isAdvance && payout.isArchived;
                      return Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          payout.employeeName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 16,
                                            color: AppColors.ink,
                                          ),
                                        ),
                                        Text(
                                          '${isArchivedAdvance ? 'Archived Cash Advance' : 'Commission Payout'}: ${_formatDate(payout.date)}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: isArchivedAdvance
                                          ? AppColors.warning.withValues(alpha: 0.15)
                                          : AppColors.success.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      isArchivedAdvance ? 'Cash Advance' : 'Payout',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: isArchivedAdvance
                                            ? const Color(0xffb45309)
                                            : AppColors.success,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 16),
                              if (payout.notes.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    payout.notes,
                                    style: const TextStyle(fontSize: 12, color: AppColors.muted),
                                  ),
                                ),
                              ...payout.paidServiceNames.map((name) => Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  children: [
                                    Icon(
                                      isArchivedAdvance ? Icons.currency_exchange : Icons.check_circle,
                                      size: 14,
                                      color: isArchivedAdvance ? const Color(0xffb45309) : AppColors.success,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        name,
                                        style: const TextStyle(fontSize: 13, color: AppColors.ink),
                                      ),
                                    ),
                                  ],
                                ),
                              )),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    '${isArchivedAdvance ? 'Amount' : 'Paid'}: ₱${payout.amount.toCurrency()}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: isArchivedAdvance ? const Color(0xffb45309) : AppColors.burgundy,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }


                    final booking = items[index];
                    final dt = booking.completedAt ?? booking.createdAt;
                    
                    if (_archiveCategoryFilter == 'Payments') {
                      return Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: AppColors.success.withValues(alpha: 0.15),
                                    child: const Icon(
                                      Icons.payments_outlined,
                                      size: 20,
                                      color: AppColors.success,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          booking.customerName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                          ),
                                        ),
                                        Text(
                                          '${booking.vehicleDisplay} • Archived: ${_formatDate(dt)}',
                                          style: const TextStyle(
                                            color: AppColors.muted,
                                            fontSize: 12,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  StatusBadge('Paid'),
                                ],
                              ),
                              const Divider(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Paid: ₱${booking.actualAmountPaid.toCurrency()} / ₱${booking.totalAmount.toCurrency()}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.success,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              ReceiptScreen(booking: booking),
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.receipt_long_outlined,
                                        size: 14,
                                      ),
                                      label: const Text(
                                        'View Receipt',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 0,
                                        ),
                                        minimumSize: const Size(0, 32),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    // Customer & Services
                    return Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _openServiceDetails(booking),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      booking.customerName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.blueGrey.withValues(
                                        alpha: 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: Colors.blueGrey,
                                        width: 0.8,
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.archive_outlined,
                                          size: 12,
                                          color: Colors.blueGrey,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'Archived',
                                          style: TextStyle(
                                            color: Colors.blueGrey,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.directions_car_outlined,
                                    size: 15,
                                    color: AppColors.muted,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(booking.vehicleDisplay, style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '₱${booking.totalAmount.toCurrency()}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.burgundy,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Archived: ${_formatDate(dt)}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.muted,
                                ),
                              ),
                              const Divider(height: 18),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: booking.services
                                    .map(
                                      (service) => Chip(
                                        label: Text(
                                          '${service.name} (${service.assignedEmployee.isNotEmpty ? service.assignedEmployee : "Unassigned"})',
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                        padding: EdgeInsets.zero,
                                        visualDensity: VisualDensity.compact,
                                        backgroundColor: AppColors.paper,
                                        side: const BorderSide(
                                          color: AppColors.border,
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Text(
                                    'Paid: ₱${booking.actualAmountPaid.toCurrency()}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.success,
                                    ),
                                  ),
                                  const Spacer(),
                                  OutlinedButton.icon(
                                    onPressed: () =>
                                        _openServiceDetails(booking),
                                    icon: const Icon(
                                      Icons.visibility_outlined,
                                      size: 14,
                                    ),
                                    label: const Text(
                                      'View',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 0,
                                      ),
                                      minimumSize: const Size(0, 30),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  FilledButton.tonalIcon(
                                    onPressed: () =>
                                        _confirmRestoreBooking(booking),
                                    icon: const Icon(
                                      Icons.unarchive_outlined,
                                      size: 14,
                                    ),
                                    label: const Text(
                                      'Restore',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    style: FilledButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 0,
                                      ),
                                      minimumSize: const Size(0, 30),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  IconButton(
                                    tooltip: 'Delete permanently',
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 18,
                                      color: Colors.redAccent,
                                    ),
                                    onPressed: () =>
                                        _confirmDeleteCustomerBooking(booking),
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 32,
                                      minHeight: 32,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildArchiveCategoryFilterChip(String label) {
    final isSelected = _archiveCategoryFilter == label;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _archiveCategoryFilter = label),
      selectedColor: AppColors.burgundyLight,
      labelStyle: TextStyle(
        color: isSelected ? AppColors.burgundy : AppColors.ink,
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
      ),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? AppColors.burgundy : AppColors.border,
        ),
      ),
    );
  }

  Widget _buildArchiveDateFilterChip(String label) {
    final isSelected = _archiveDateFilter == label;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _archiveDateFilter = label),
      selectedColor: AppColors.burgundyLight,
      labelStyle: TextStyle(
        color: isSelected ? AppColors.burgundy : AppColors.ink,
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
      ),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? AppColors.burgundy : AppColors.border,
        ),
      ),
    );
  }

  Future<void> _editEmployee(Employee employee) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _AddGenericRecordScreen(
          module: AppModule.employees,
          employee: employee,
        ),
      ),
    );
    if (result == true && mounted) setState(() {});
  }

  Future<void> _editMaterial(MaterialItem material) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddMaterialScreen(material: material)),
    );
    if (result == true && mounted) setState(() {});
  }
}

class _AddGenericRecordScreen extends StatefulWidget {
  const _AddGenericRecordScreen({required this.module, this.employee});
  final AppModule module;
  final Employee? employee;

  @override
  State<_AddGenericRecordScreen> createState() =>
      _AddGenericRecordScreenState();
}

class _AddGenericRecordScreenState extends State<_AddGenericRecordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.employee?.name ?? '');
  late final _third = TextEditingController(text: widget.employee?.phone ?? '');

  static const _roleOptions = [
    'Detailer',
    'Painter',
    'Technician',
    'Helper',
    'Manager',
    'Other',
  ];

  late String _selectedRole;

  @override
  void initState() {
    super.initState();
    final existingRole = widget.employee?.role ?? '';
    _selectedRole = _roleOptions.contains(existingRole)
        ? existingRole
        : (_roleOptions.first);
  }

  @override
  void dispose() {
    _name.dispose();
    _third.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final data = AppData.instance;
    if (widget.module == AppModule.employees) {
      final employee = widget.employee;
      if (employee == null) {
        data.addEmployee(
          Employee(
            name: _name.text.trim(),
            role: _selectedRole,
            phone: _third.text.trim(),
          ),
        );
      } else {
        employee.name = _name.text.trim();
        employee.role = _selectedRole;
        employee.phone = _third.text.trim();
        data.updateEmployee(employee);
      }
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        title: Text('${widget.employee != null ? 'Edit' : 'Add'} Employee'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Employee Full Name *',
                hintText: 'e.g. Juan dela Cruz',
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _selectedRole,
              decoration: const InputDecoration(
                labelText: 'Role *',
                prefixIcon: Icon(Icons.work_outline, size: 20),
              ),
              items: _roleOptions
                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedRole = val);
              },
              validator: (v) =>
                  v == null || v.isEmpty ? 'Please select a role' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _third,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone Number *',
                hintText: 'e.g. 0917 123 4567',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'This field is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.burgundy,
                minimumSize: const Size.fromHeight(48),
              ),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}


