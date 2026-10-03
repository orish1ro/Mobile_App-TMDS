import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_colors.dart';
import '../../models/customer_booking.dart';
import '../../models/employee.dart';
import '../../models/employee_payout.dart';
import '../../models/material.dart';
import '../../models/service_item.dart';
import '../../services/app_data.dart';
import '../../widgets/status_badge.dart';
import '../customer/add_customer_screen.dart';
import '../service/receipt_screen.dart';
import '../service/service_detail_screen.dart';

enum AppModule { customers, services, employees, materials, payments }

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
  };

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final minute = dt.minute.toString().padLeft(2, '0');
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year} • $hour:$minute $period';
  }

  String _formatDateShort(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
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

  void _openAddGenericRecord() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _AddGenericRecordScreen(module: widget.module),
      ),
    );
    if (result == true && mounted) {
      setState(() {});
    }
  }

  // Quick dialog to record installment payment on vehicle
  void _openRecordPaymentDialog(CustomerBooking booking) {
    final amountController = TextEditingController(
      text: booking.balance.toStringAsFixed(0),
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
          content: Column(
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
                    'Balance: ₱${booking.balance.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.burgundy,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    'Total: ₱${booking.totalAmount.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 12, color: AppColors.muted),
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
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final pay = double.tryParse(amountController.text.trim().replaceAll(',', '')) ?? 0.0;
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
                        '₱${pay.toStringAsFixed(0)} payment recorded for ${booking.customerName}! Remaining balance: ₱${booking.balance.toStringAsFixed(0)}',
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
      appBar: AppBar(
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
          if (widget.module == AppModule.employees ||
              widget.module == AppModule.materials)
            IconButton(
              tooltip: 'Add ${switch (widget.module) {
                AppModule.employees => 'Employee',
                AppModule.materials => 'Material Record',
                _ => 'Item',
              }}',
              icon: const Icon(Icons.add),
              onPressed: _openAddGenericRecord,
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
                  label: Text(
                    switch (widget.module) {
                      AppModule.employees => 'Add Employee',
                      AppModule.materials => 'Add Material Record',
                      _ => 'Add',
                    },
                  ),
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
        } else {
          return _buildPaymentsView(data);
        }
      },
    );
  }

  // --- 1. CUSTOMERS & SERVICES VIEW ---
  Widget _buildCustomersAndServicesView(AppData data) {
    final query = searchController.text.trim().toLowerCase();
    final sourceList = _selectedFilter == 'Archived'
        ? data.archivedBookings
        : data.activeBookings;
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
        'Working' => booking.serviceStatus == 'Working',
        'Completed' => booking.serviceStatus == 'Completed',
        'Released' => booking.serviceStatus == 'Released',
        'Archived' => true,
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
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              _buildFilterChip('All'),
              const SizedBox(width: 8),
              _buildFilterChip('Pending'),
              const SizedBox(width: 8),
              _buildFilterChip('Working'),
              const SizedBox(width: 8),
              _buildFilterChip('Completed'),
              const SizedBox(width: 8),
              _buildFilterChip('Released'),
              const SizedBox(width: 8),
              _buildFilterChip('Archived'),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.directions_car_outlined,
                        size: 48,
                        color: AppColors.muted,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'No bookings match your filter.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _openAddCustomerAndService,
                        icon: const Icon(Icons.add),
                        label: const Text('Add Customer & Service'),
                      ),
                    ],
                  ),
                )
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
                                  Text(
                                    booking.vehicleDisplay,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '₱${booking.totalAmount.toStringAsFixed(0)}',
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
                                    'Paid: ₱${booking.actualAmountPaid.toStringAsFixed(0)} • Bal: ₱${booking.balance.toStringAsFixed(0)}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: booking.balance <= 0
                                          ? AppColors.success
                                          : AppColors.burgundy,
                                    ),
                                  ),
                                  const Spacer(),
                                  if (booking.balance > 0)
                                    TextButton.icon(
                                      onPressed: () =>
                                          _openRecordPaymentDialog(booking),
                                      icon: const Icon(
                                        Icons.payment,
                                        size: 14,
                                        color: AppColors.burgundy,
                                      ),
                                      label: const Text(
                                        'Pay Bal',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AppColors.burgundy,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 0,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize: MaterialTapTargetSize
                                            .shrinkWrap,
                                      ),
                                    ),
                                  const SizedBox(width: 4),
                                  TextButton.icon(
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
                                      style: TextStyle(fontSize: 11),
                                    ),
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 0,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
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
    final filtered = data.bookings.where((b) {
      if (_paymentFilter == 'All') return true;
      if (_paymentFilter == 'Paid') return b.paymentStatus == 'Paid';
      if (_paymentFilter == 'Partial') return b.paymentStatus == 'Partial';
      if (_paymentFilter == 'Unpaid') return b.paymentStatus == 'Unpaid';
      return true;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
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
                      child: ListTile(
                        onTap: () => _openServiceDetails(booking),
                        leading: CircleAvatar(
                          backgroundColor: booking.paymentStatus == 'Paid'
                              ? AppColors.success.withValues(alpha: 0.15)
                              : AppColors.burgundyLight,
                          child: Icon(
                            Icons.payments_outlined,
                            color: booking.paymentStatus == 'Paid'
                                ? AppColors.success
                                : AppColors.burgundy,
                          ),
                        ),
                        title: Text(
                          booking.customerName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${booking.vehicleDisplay} • Total: ₱${booking.totalAmount.toStringAsFixed(0)}\n'
                          'Paid: ₱${booking.actualAmountPaid.toStringAsFixed(0)} • Bal: ₱${booking.balance.toStringAsFixed(0)}',
                        ),
                        isThreeLine: true,
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            StatusBadge(booking.paymentStatus),
                            if (booking.balance > 0)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Due: ₱${booking.balance.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.burgundy,
                                  ),
                                ),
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
            items: [
              'All roles',
              ...data.employees.map((employee) => employee.role).toSet(),
            ]
                .map((role) => DropdownMenuItem(value: role, child: Text(role)))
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
                    final completedJobs = data.getEmployeeCompletedServices(emp.name);
                    final totalEarnings = data.getEmployeeTotalCommission(emp.name);
                    final unpaid = data.getEmployeeUnpaidCommission(emp.name);
                    final paid = data.getEmployeePaidCommission(emp.name);
                    final historyCount = data.getEmployeePayoutHistory(emp.name).length;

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
                          child: const Icon(Icons.person, color: AppColors.burgundy),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                emp.name,
                                style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (unpaid > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.burgundy.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'Unpaid: ₱${unpaid.toStringAsFixed(0)}',
                                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.burgundy),
                                ),
                              )
                            else if (totalEarnings > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.success.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'All Paid Up',
                                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.success),
                                ),
                              )
                            else
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.grey.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'No Jobs Yet',
                                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.grey),
                                ),
                              ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${emp.role} • ${emp.phone}', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                            const SizedBox(height: 8),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _metricBox('Earnings', '₱${totalEarnings.toStringAsFixed(0)}', AppColors.ink),
                                  const SizedBox(width: 8),
                                  _metricBox('Unpaid', '₱${unpaid.toStringAsFixed(0)}', AppColors.burgundy),
                                  const SizedBox(width: 8),
                                  _metricBox('CA Bal', '₱${emp.cashAdvanceBalance.toStringAsFixed(0)}', AppColors.warning),
                                  const SizedBox(width: 8),
                                  _metricBox('Paid', '₱${paid.toStringAsFixed(0)}', AppColors.success),
                                  const SizedBox(width: 8),
                                  _metricBox('Active', '${activeJobs.length}', AppColors.ink),
                                  const SizedBox(width: 8),
                                  OutlinedButton.icon(
                                    onPressed: () => _openAddCashAdvanceDialog(emp),
                                    icon: const Icon(Icons.currency_exchange, size: 14),
                                    label: const Text('Give Advance', style: TextStyle(fontSize: 12)),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.ink,
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                                      minimumSize: const Size(0, 36),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton.icon(
                                    onPressed: () => _openRecordPayoutDialog(
                                      emp,
                                      unpaid,
                                      [...completedJobs, ...activeJobs],
                                    ),
                                    icon: const Icon(Icons.payments_outlined, size: 14),
                                    label: const Text('Record Payment', style: TextStyle(fontSize: 12)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.burgundy,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                                      minimumSize: const Size(0, 36),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton.icon(
                                    onPressed: () => _openEmployeePaymentHistoryDialog(emp),
                                    icon: const Icon(Icons.receipt_long, size: 14),
                                    label: Text(
                                      'View Records ($historyCount)',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.burgundy,
                                      side: const BorderSide(color: AppColors.burgundy),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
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
                              child: Text('No jobs assigned yet', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                            )
                          else ...[
                            if (activeJobs.isNotEmpty) ...[
                              const Padding(
                                padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                                child: Text('Active Jobs (Tap status to edit/pay)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.ink)),
                              ),
                              ...activeJobs.map((job) => _buildJobItem(job.booking, job.service)),
                            ],
                            if (completedJobs.isNotEmpty) ...[
                              const Padding(
                                padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                                child: Text('Completed Jobs (Tap status to edit/pay)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.ink)),
                              ),
                              ...completedJobs.map((job) => _buildJobItem(job.booking, job.service)),
                            ],
                          ],
                          const Divider(height: 16),
                          _buildPayoutHistorySection(data, emp),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  onPressed: () => _editEmployee(emp),
                                  icon: const Icon(Icons.edit_outlined, size: 16),
                                  label: const Text('Edit Employee'),
                                  style: TextButton.styleFrom(foregroundColor: AppColors.ink),
                                ),
                                TextButton.icon(
                                  onPressed: () => _confirmDeleteEmployee(data, emp),
                                  icon: const Icon(Icons.delete_outline, size: 16),
                                  label: const Text('Delete'),
                                  style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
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
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                const Icon(Icons.currency_exchange, color: AppColors.burgundy, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Advance Payment: ${emp.name}',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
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
                      style: const TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                    const SizedBox(height: 14),

                    // Amount Given
                    TextFormField(
                      controller: amtController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Advance Amount Given (₱) *',
                        hintText: 'e.g. 500',
                        prefixIcon: Icon(Icons.attach_money, size: 20),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Secure Payment Date Picker
                    const Text('Payment Date (Secured)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.ink)),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: advanceDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                          builder: (context, child) => Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: const ColorScheme.light(primary: AppColors.burgundy),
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
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
                                const Icon(Icons.calendar_month, size: 18, color: AppColors.burgundy),
                                const SizedBox(width: 8),
                                Text(
                                  _formatDate(advanceDate),
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                ),
                              ],
                            ),
                            const Text('Change Date', style: TextStyle(color: AppColors.burgundy, fontSize: 12, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Ongoing / Active Job Association
                    if (activeJobs.isNotEmpty) ...[
                      const Text('Link to Ongoing Job (Optional)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.ink)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String?>(
                        initialValue: selectedJob,
                        isExpanded: true,
                        decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                        items: [
                          const DropdownMenuItem(value: null, child: Text('General Advance (Not linked to single job)')),
                          ...activeJobs.map((j) => DropdownMenuItem(
                            value: '${j.service.name} (${j.booking.customerName})',
                            child: Text(
                              '${j.service.name} - ${j.booking.customerName}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13),
                            ),
                          )),
                        ],
                        onChanged: (val) => setModalState(() => selectedJob = val),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Payment Method
                    const Text('Payment Method', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.ink)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: selectedMethod,
                      isExpanded: true,
                      decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                      items: ['Cash', 'GCash', 'Maya', 'Bank Transfer']
                          .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setModalState(() => selectedMethod = val);
                      },
                    ),
                    const SizedBox(height: 14),

                    // Reference Number
                    TextField(
                      controller: refController,
                      decoration: const InputDecoration(
                        labelText: 'Reference Number (Optional)',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: AppColors.muted))),
              FilledButton(
                onPressed: () {
                  final amt = double.tryParse(amtController.text.trim().replaceAll(',', '')) ?? 0.0;
                  if (amt <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a valid amount greater than 0'), backgroundColor: Colors.redAccent));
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
                      content: Text('Advance of ₱${amt.toStringAsFixed(0)} recorded for ${emp.name} on ${_formatDateShort(advanceDate)}'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                },
                style: FilledButton.styleFrom(backgroundColor: AppColors.burgundy, foregroundColor: Colors.white),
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
    final selectedJobIds = unpaidJobs.map((j) => '${j.booking.id}_${j.service.id}').toSet();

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
    double maxDeductibleCA = emp.cashAdvanceBalance > currentSubtotal ? currentSubtotal : emp.cashAdvanceBalance;
    double initialPayout = deductCA ? currentSubtotal - maxDeductibleCA : currentSubtotal;

    String selectedMethod = 'Cash';
    final refController = TextEditingController();
    final noteController = TextEditingController();
    final amountGivenController = TextEditingController(
      text: initialPayout > 0 ? initialPayout.toStringAsFixed(0) : '0',
    );
    DateTime paymentDate = DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final curJobsTotal = calculateSelectedTotal();
          final curMaxDeductible = emp.cashAdvanceBalance > curJobsTotal ? curJobsTotal : emp.cashAdvanceBalance;
          final suggestedPayout = deductCA ? curJobsTotal - curMaxDeductible : curJobsTotal;

          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Record Payment', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: AppColors.ink)),
                const SizedBox(height: 4),
                Text('Paying ${emp.name} (Unpaid Comm: ₱${unpaidTotal.toStringAsFixed(0)})', style: const TextStyle(fontSize: 13, color: AppColors.muted)),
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
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Amount Given / Paid (₱) *',
                        hintText: 'Manually put how much you gave',
                        prefixIcon: const Icon(Icons.payments, size: 20),
                        suffixText: 'Suggested: ₱${suggestedPayout.toStringAsFixed(0)}',
                        suffixStyle: const TextStyle(fontSize: 11, color: AppColors.muted),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Secure Payment Date
                    const Text('Payment Date (Secured)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.ink)),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: paymentDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                          builder: (context, child) => Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: const ColorScheme.light(primary: AppColors.burgundy),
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
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
                                const Icon(Icons.calendar_month, size: 18, color: AppColors.burgundy),
                                const SizedBox(width: 8),
                                Text(
                                  _formatDate(paymentDate),
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                ),
                              ],
                            ),
                            const Text('Change Date', style: TextStyle(color: AppColors.burgundy, fontSize: 12, fontWeight: FontWeight.w600)),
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
                          border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Outstanding CA: ₱${emp.cashAdvanceBalance.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                            CheckboxListTile(
                              value: deductCA,
                              onChanged: (val) {
                                setModalState(() {
                                  deductCA = val ?? false;
                                  final newSug = deductCA ? curJobsTotal - curMaxDeductible : curJobsTotal;
                                  amountGivenController.text = newSug.toStringAsFixed(0);
                                });
                              },
                              title: const Text('Deduct CA from this payout', style: TextStyle(fontSize: 13)),
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                            ),
                            if (deductCA)
                              Text('Deducting: ₱${curMaxDeductible.toStringAsFixed(0)} from CA', style: const TextStyle(color: AppColors.burgundy, fontSize: 12, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Payment Method
                    const Text('Payment Method', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.ink)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: selectedMethod,
                      isExpanded: true,
                      decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                      items: ['Cash', 'GCash', 'Maya', 'Bank Transfer']
                          .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setModalState(() => selectedMethod = val);
                      },
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: refController,
                      decoration: const InputDecoration(
                        labelText: 'Reference Number (Optional)',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: noteController,
                      decoration: const InputDecoration(
                        labelText: 'Note / Memo (Optional)',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Jobs selection (if unpaid jobs exist)
                    if (unpaidJobs.isNotEmpty) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Select Jobs Covered:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.ink)),
                          TextButton(
                            onPressed: () {
                              setModalState(() {
                                if (selectedJobIds.length == unpaidJobs.length) {
                                  selectedJobIds.clear();
                                } else {
                                  selectedJobIds.addAll(unpaidJobs.map((j) => '${j.booking.id}_${j.service.id}'));
                                }
                                final newTotal = calculateSelectedTotal();
                                final newDed = emp.cashAdvanceBalance > newTotal ? newTotal : emp.cashAdvanceBalance;
                                final newSug = deductCA ? newTotal - newDed : newTotal;
                                amountGivenController.text = newSug.toStringAsFixed(0);
                              });
                            },
                            child: Text(
                              selectedJobIds.length == unpaidJobs.length ? 'Deselect All' : 'Select All',
                              style: const TextStyle(fontSize: 12, color: AppColors.burgundy),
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
                              title: Text(job.service.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                              subtitle: Text('${job.booking.customerName} • ${job.booking.vehicleDisplay}', style: const TextStyle(fontSize: 11)),
                              secondary: Text('₱${job.service.employeeShare.toStringAsFixed(0)}', style: const TextStyle(fontSize: 13, color: AppColors.burgundy, fontWeight: FontWeight.w700)),
                              onChanged: (val) {
                                setModalState(() {
                                  if (val == true) {
                                    selectedJobIds.add(key);
                                  } else {
                                    selectedJobIds.remove(key);
                                  }
                                  final newTotal = calculateSelectedTotal();
                                  final newDed = emp.cashAdvanceBalance > newTotal ? newTotal : emp.cashAdvanceBalance;
                                  final newSug = deductCA ? newTotal - newDed : newTotal;
                                  amountGivenController.text = newSug.toStringAsFixed(0);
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
                child: const Text('Cancel', style: TextStyle(color: AppColors.muted)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.burgundy, foregroundColor: Colors.white),
                onPressed: () {
                  final manualAmt = double.tryParse(amountGivenController.text.trim().replaceAll(',', '')) ?? 0.0;
                  if (manualAmt <= 0 && selectedJobIds.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please enter an amount or select jobs to pay'), backgroundColor: Colors.redAccent),
                    );
                    return;
                  }

                  final coveredJobs = unpaidJobs.where((j) => selectedJobIds.contains('${j.booking.id}_${j.service.id}')).toList();
                  final items = coveredJobs.map((j) => (
                    bookingId: j.booking.id,
                    serviceId: j.service.id,
                    serviceName: j.service.name,
                  )).toList();

                  AppData.instance.recordEmployeePayout(
                    employeeName: emp.name,
                    amount: manualAmt,
                    date: paymentDate,
                    paymentMethod: selectedMethod,
                    deductedCA: deductCA ? curMaxDeductible : 0.0,
                    referenceNumber: refController.text.trim(),
                    notes: noteController.text.trim().isNotEmpty
                        ? noteController.text.trim()
                        : (items.isNotEmpty ? 'Payout for ${items.length} job(s)' : 'Direct payment to employee'),
                    paidItems: items,
                  );

                  Navigator.pop(ctx);
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Payment of ₱${manualAmt.toStringAsFixed(0)} recorded for ${emp.name} on ${_formatDateShort(paymentDate)}'),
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

  // Dedicated dialog to view all payments and advances given to an employee
  void _openEmployeePaymentHistoryDialog(Employee emp) {
    String filter = 'All';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final data = AppData.instance;
          final allHistory = data.getEmployeePayoutHistory(emp.name);
          final filtered = allHistory.where((p) {
            if (filter == 'Advances') return p.isAdvance;
            if (filter == 'Payouts') return !p.isAdvance;
            return true;
          }).toList();

          final totalEarnings = data.getEmployeeTotalCommission(emp.name);
          final totalPaid = data.getEmployeePaidCommission(emp.name);
          final totalAdvances = allHistory
              .where((p) => p.isAdvance)
              .fold<double>(0, (sum, p) => sum + p.amount);

          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                const Icon(Icons.receipt_long, color: AppColors.burgundy, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Payment & Advance Records: ${emp.name}',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 500,
              height: 520,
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
                        _metricBox('Earned', '₱${totalEarnings.toStringAsFixed(0)}', AppColors.ink),
                        _metricBox('Total Paid', '₱${totalPaid.toStringAsFixed(0)}', AppColors.success),
                        _metricBox('Total CA', '₱${totalAdvances.toStringAsFixed(0)}', AppColors.warning),
                        _metricBox('CA Bal', '₱${emp.cashAdvanceBalance.toStringAsFixed(0)}', const Color(0xffb45309)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Filter Chips
                  Row(
                    children: [
                      ChoiceChip(
                        label: Text('All (${allHistory.length})'),
                        selected: filter == 'All',
                        selectedColor: AppColors.burgundyLight,
                        onSelected: (val) {
                          if (val) setModalState(() => filter = 'All');
                        },
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: Text('Advances (${allHistory.where((p) => p.isAdvance).length})'),
                        selected: filter == 'Advances',
                        selectedColor: AppColors.warning.withValues(alpha: 0.2),
                        onSelected: (val) {
                          if (val) setModalState(() => filter = 'Advances');
                        },
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: Text('Payouts (${allHistory.where((p) => !p.isAdvance).length})'),
                        selected: filter == 'Payouts',
                        selectedColor: AppColors.success.withValues(alpha: 0.2),
                        onSelected: (val) {
                          if (val) setModalState(() => filter = 'Payouts');
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // History List
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.history_toggle_off, size: 40, color: AppColors.muted),
                                const SizedBox(height: 8),
                                Text(
                                  filter == 'All'
                                      ? 'No payment or advance records yet.'
                                      : 'No $filter records found.',
                                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 6),
                            itemBuilder: (context, i) {
                              final p = filtered[i];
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
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  final unpaid = data.getEmployeeUnpaidCommission(emp.name);
                  final jobs = [
                    ...data.getEmployeeCompletedServices(emp.name),
                    ...data.getEmployeeActiveServices(emp.name),
                  ];
                  _openRecordPayoutDialog(emp, unpaid, jobs);
                },
                icon: const Icon(Icons.payments, size: 16),
                label: const Text('+ Record Payment'),
                style: FilledButton.styleFrom(backgroundColor: AppColors.burgundy),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close', style: TextStyle(color: AppColors.muted)),
              ),
            ],
          );
        },
      ),
    );
  }

  // Dialog to edit individual job commission and pay status
  void _openEditJobPayStatusDialog(CustomerBooking booking, ServiceItem service) {
    bool isPaid = service.commissionPaid;
    final shareController = TextEditingController(
      text: service.employeeShare.toStringAsFixed(0),
    );

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.ink),
                  ),
                  Text(
                    'Vehicle: ${booking.vehicleDisplay}',
                    style: const TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                  const SizedBox(height: 16),

                  // Pay Status Toggle
                  const Text('Payment Status to Worker', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => setModalState(() => isPaid = false),
                          icon: Icon(
                            isPaid ? Icons.radio_button_unchecked : Icons.radio_button_checked,
                            color: !isPaid ? AppColors.burgundy : AppColors.muted,
                            size: 18,
                          ),
                          label: Text(
                            'Unpaid',
                            style: TextStyle(
                              color: !isPaid ? AppColors.burgundy : AppColors.muted,
                              fontWeight: !isPaid ? FontWeight.w800 : FontWeight.w500,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: !isPaid ? AppColors.burgundy : AppColors.border,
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
                            isPaid ? Icons.check_circle : Icons.radio_button_unchecked,
                            color: isPaid ? AppColors.success : AppColors.muted,
                            size: 18,
                          ),
                          label: Text(
                            'Paid',
                            style: TextStyle(
                              color: isPaid ? AppColors.success : AppColors.muted,
                              fontWeight: isPaid ? FontWeight.w800 : FontWeight.w500,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: isPaid ? AppColors.success : AppColors.border,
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
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
                child: const Text('Cancel', style: TextStyle(color: AppColors.muted)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.burgundy, foregroundColor: Colors.white),
                onPressed: () {
                  final newShare = double.tryParse(shareController.text.trim().replaceAll(',', '')) ?? service.employeeShare;
                  AppData.instance.updateServiceCommission(
                    bookingId: booking.id,
                    serviceId: service.id,
                    employeeShare: newShare,
                    isPaid: isPaid,
                  );
                  Navigator.pop(ctx);
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Updated "${service.name}" pay status to ${isPaid ? "PAID" : "UNPAID"} (₱${newShare.toStringAsFixed(0)})'),
                      backgroundColor: isPaid ? AppColors.success : AppColors.burgundy,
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

  // Dialog to edit an advance or payout record (amount given, secure dates, method, notes)
  void _openEditPayoutDialog(EmployeePayout payout) {
    final amtController = TextEditingController(text: payout.amount.toStringAsFixed(0));
    final noteController = TextEditingController(text: payout.notes);
    final refController = TextEditingController(text: payout.referenceNumber);
    DateTime secureDate = payout.date;
    String selectedMethod = payout.paymentMethod;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                const Icon(Icons.edit_note, color: AppColors.burgundy, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Edit ${payout.payoutType}',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 380,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Employee: ${payout.employeeName}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.ink)),
                    const SizedBox(height: 14),

                    // Amount Given (editable manually)
                    TextFormField(
                      controller: amtController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Amount Given (₱) *',
                        prefixIcon: Icon(Icons.attach_money, size: 20),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Secure Payment Date
                    const Text('Payment Date (Secured)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: secureDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                          builder: (context, child) => Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: const ColorScheme.light(primary: AppColors.burgundy),
                            ),
                            child: child!,
                          ),
                        );
                        if (picked != null) {
                          setModalState(() {
                            secureDate = DateTime(
                              picked.year,
                              picked.month,
                              picked.day,
                              secureDate.hour,
                              secureDate.minute,
                            );
                          });
                        }
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
                                const Icon(Icons.calendar_month, size: 18, color: AppColors.burgundy),
                                const SizedBox(width: 8),
                                Text(
                                  _formatDate(secureDate),
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                ),
                              ],
                            ),
                            const Text('Change Date', style: TextStyle(color: AppColors.burgundy, fontSize: 12, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Payment Method
                    const Text('Payment Method', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: selectedMethod,
                      isExpanded: true,
                      decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                      items: ['Cash', 'GCash', 'Maya', 'Bank Transfer']
                          .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setModalState(() => selectedMethod = val);
                      },
                    ),
                    const SizedBox(height: 14),

                    // Reference Number
                    TextField(
                      controller: refController,
                      decoration: const InputDecoration(
                        labelText: 'Reference Number (Optional)',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Notes
                    TextFormField(
                      controller: noteController,
                      decoration: const InputDecoration(
                        labelText: 'Note / Details',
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
                child: const Text('Cancel', style: TextStyle(color: AppColors.muted)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.burgundy, foregroundColor: Colors.white),
                onPressed: () {
                  final newAmt = double.tryParse(amtController.text.trim().replaceAll(',', '')) ?? payout.amount;
                  AppData.instance.updateEmployeePayout(
                    payoutId: payout.id,
                    newAmount: newAmt,
                    newDate: secureDate,
                    newPaymentMethod: selectedMethod,
                    newReferenceNumber: refController.text.trim(),
                    newNotes: noteController.text.trim(),
                  );
                  Navigator.pop(ctx);
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Payment record updated successfully!'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                },
                child: const Text('Save Changes'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPayoutHistorySection(AppData data, Employee emp) {
    final history = data.getEmployeePayoutHistory(emp.name);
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
                  Icon(Icons.history, size: 16, color: AppColors.ink),
                  SizedBox(width: 6),
                  Text(
                    'Payment & Advance History',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.ink),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => _openEmployeePaymentHistoryDialog(emp),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  minimumSize: Size.zero,
                ),
                child: Text(
                  'Full View (${history.length})',
                  style: const TextStyle(fontSize: 12, color: AppColors.burgundy, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (history.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.paper,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: const Text(
                'No advance or payout records yet.',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            )
          else
            ...history.map((p) => _buildHistoryItem(data, p)),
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
              color: p.isAdvance
                  ? AppColors.warning.withValues(alpha: 0.15)
                  : AppColors.success.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              p.isAdvance ? 'Advance' : 'Payout',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: p.isAdvance ? const Color(0xffb45309) : AppColors.success,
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
                      '₱${p.amount.toStringAsFixed(0)} • ${p.paymentMethod}',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.ink),
                    ),
                    Text(
                      _formatDate(p.date),
                      style: const TextStyle(fontSize: 11, color: AppColors.muted, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                if (p.notes.isNotEmpty || p.paidServiceNames.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    p.notes.isNotEmpty ? p.notes : p.paidServiceNames.join(', '),
                    style: const TextStyle(fontSize: 11, color: AppColors.muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 16, color: AppColors.ink),
            tooltip: 'Edit payment amount / date',
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(),
            onPressed: () => _openEditPayoutDialog(p),
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 16, color: Colors.redAccent),
            tooltip: 'Delete payment record',
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(),
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete Payment Record'),
                  content: Text('Are you sure you want to delete this ₱${p.amount.toStringAsFixed(0)} record? Any CA balance will be adjusted.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
                      onPressed: () {
                        data.deleteEmployeePayout(p.id);
                        Navigator.pop(ctx);
                        setState(() {});
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Payment record deleted'), backgroundColor: Colors.redAccent),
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
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () {
              data.removeEmployee(emp);
              Navigator.pop(ctx);
              setState(() {});
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${emp.name} removed'), backgroundColor: Colors.redAccent));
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
                  Text(booking.customerName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  Text('${service.name} • ${booking.vehicleDisplay}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('₱${service.employeeShare.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.burgundy)),
                const SizedBox(height: 4),
                InkWell(
                  onTap: () => _openEditJobPayStatusDialog(booking, service),
                  borderRadius: BorderRadius.circular(4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: service.commissionPaid ? AppColors.success.withValues(alpha: 0.12) : AppColors.burgundy.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: service.commissionPaid ? AppColors.success : AppColors.burgundy,
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          service.commissionPaid ? Icons.check_circle : Icons.pending_outlined,
                          size: 11,
                          color: service.commissionPaid ? AppColors.success : AppColors.burgundy,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          service.commissionPaid ? 'Paid (Edit)' : 'Unpaid (Pay)',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: service.commissionPaid ? AppColors.success : AppColors.burgundy,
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
          Text(label, style: const TextStyle(fontSize: 10, color: AppColors.muted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(fontSize: 13, color: valueColor, fontWeight: FontWeight.w800)),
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
            onTap: mat.receiptPath != null ? () => _viewPhoto(mat.receiptPath!) : null,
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
                        errorBuilder: (context, error, stackTrace) => CircleAvatar(
                          backgroundColor: AppColors.burgundyLight,
                          child: const Icon(Icons.inventory_2, color: AppColors.burgundy),
                        ),
                      ),
                    ),
                  )
                : CircleAvatar(
                    backgroundColor: AppColors.burgundyLight,
                    child: const Icon(Icons.inventory_2, color: AppColors.burgundy),
                  ),
            title: Text(
              mat.name,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              'Qty: ${mat.quantity} in stock • ₱${mat.price.toStringAsFixed(0)} ea\n'
              '${mat.receiptPath != null ? '📷 Photo attached (tap to view)' : 'No photo'}',
            ),
            isThreeLine: true,
            trailing: PopupMenuButton<String>(
              onSelected: (action) {
                if (action == 'delete') {
                  data.removeMaterial(mat);
                }
                if (action == 'edit') _editMaterial(mat);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ),
        );
      },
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
      MaterialPageRoute(
        builder: (_) => _AddGenericRecordScreen(
          module: AppModule.materials,
          material: material,
        ),
      ),
    );
    if (result == true && mounted) setState(() {});
  }
}

class _AddGenericRecordScreen extends StatefulWidget {
  const _AddGenericRecordScreen({
    required this.module,
    this.employee,
    this.material,
  });
  final AppModule module;
  final Employee? employee;
  final MaterialItem? material;

  @override
  State<_AddGenericRecordScreen> createState() =>
      _AddGenericRecordScreenState();
}

class _AddGenericRecordScreenState extends State<_AddGenericRecordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.employee?.name ?? widget.material?.name ?? '',
  );
  late final _second = TextEditingController(
    text: widget.employee?.role ?? widget.material?.quantity.toString() ?? '',
  );
  late final _third = TextEditingController(
    text: widget.employee?.phone ?? widget.material?.price.toString() ?? '',
  );
  String? receiptPath;

  @override
  void initState() {
    super.initState();
    receiptPath = widget.material?.receiptPath;
  }

  @override
  void dispose() {
    _name.dispose();
    _second.dispose();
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
            role: _second.text.trim(),
            phone: _third.text.trim(),
          ),
        );
      } else {
        employee.name = _name.text.trim();
        employee.role = _second.text.trim();
        employee.phone = _third.text.trim();
        data.updateEmployee(employee);
      }
    } else if (widget.module == AppModule.materials) {
      final material = widget.material;
      if (material == null) {
        data.addMaterial(
          MaterialItem(
            name: _name.text.trim(),
            quantity: int.tryParse(_second.text.trim()) ?? 0,
            price: double.tryParse(_third.text.trim().replaceAll(',', '')) ?? 0,
            receiptPath: receiptPath,
          ),
        );
      } else {
        material.name = _name.text.trim();
        material.quantity =
            int.tryParse(_second.text.trim()) ?? material.quantity;
        material.price = double.tryParse(_third.text.trim().replaceAll(',', '')) ?? material.price;
        material.receiptPath = receiptPath ?? material.receiptPath;
        data.updateMaterial(material);
      }
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final isEmp = widget.module == AppModule.employees;
    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        title: Text(
          '${widget.employee != null || widget.material != null ? 'Edit' : 'Add'} ${isEmp ? 'Employee' : 'Material Record'}',
        ),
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
              decoration: InputDecoration(
                labelText: isEmp ? 'Employee Full Name *' : 'Material / Item Name *',
                hintText: isEmp ? 'e.g. Juan dela Cruz' : 'e.g. Meguiar\'s Wax 500ml',
              ),
              validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
            ),
            if (!isEmp) ...[
              const SizedBox(height: 14),
              // Photo picker from library
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final picker = ImagePicker();
                        final image = await picker.pickImage(
                          source: ImageSource.gallery,
                        );
                        if (image != null && mounted) {
                          setState(() => receiptPath = image.path);
                        }
                      },
                      icon: const Icon(Icons.photo_library_outlined),
                      label: Text(
                        receiptPath == null
                            ? 'Pick photo from library (optional)'
                            : 'Photo picked from library',
                      ),
                    ),
                  ),
                  if (receiptPath != null) ...[
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => Dialog(
                            child: Image.file(File(receiptPath!)),
                          ),
                        );
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.file(
                          File(receiptPath!),
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      tooltip: 'Remove photo',
                      onPressed: () => setState(() => receiptPath = null),
                    ),
                  ],
                ],
              ),
            ],
            const SizedBox(height: 14),
            TextFormField(
              controller: _second,
              keyboardType: isEmp ? TextInputType.text : TextInputType.number,
              decoration: InputDecoration(
                labelText: isEmp
                    ? 'Role (e.g. Detailer, Painter, Technician) *'
                    : 'Quantity in Stock *',
                hintText: isEmp ? 'e.g. Master Detailer' : 'e.g. 10',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'This field is required';
                if (!isEmp) {
                  final parsed = int.tryParse(v.trim());
                  if (parsed == null || parsed < 0) {
                    return 'Enter a valid non-negative integer';
                  }
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _third,
              keyboardType: isEmp ? TextInputType.phone : const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: isEmp ? 'Phone Number *' : 'Unit Price (₱) *',
                hintText: isEmp ? 'e.g. 0917 123 4567' : 'e.g. 350.00',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'This field is required';
                if (!isEmp) {
                  final parsed = double.tryParse(v.trim().replaceAll(',', ''));
                  if (parsed == null || parsed < 0) {
                    return 'Enter a valid non-negative price';
                  }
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
