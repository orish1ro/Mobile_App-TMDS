class EmployeePayout {
  EmployeePayout({
    required this.id,
    required this.employeeName,
    required this.amount,
    required this.date,
    this.paymentMethod = 'Cash',
    this.referenceNumber = '',
    this.notes = '',
    this.payoutType = 'Commission Payout',
    this.paidServiceNames = const [],
    this.paidJobCount = 0,
    this.isArchived = false,
  });

  final String id;
  String employeeName;
  double amount;
  DateTime date;
  String paymentMethod;
  String referenceNumber;
  String notes;
  String payoutType; // 'Advance Payment' or 'Commission Payout'
  List<String> paidServiceNames;
  int paidJobCount;
  bool isArchived; // true when manually archived (cash advances)

  bool get isAdvance => payoutType == 'Advance Payment';

  Map<String, dynamic> toMap() => {
    'id': id,
    'employee_name': employeeName,
    'amount': amount,
    'date': date.toIso8601String(),
    'payment_method': paymentMethod,
    'reference_number': referenceNumber,
    'notes': notes,
    'payout_type': payoutType,
    'paid_service_names': paidServiceNames,
    'paid_job_count': paidJobCount,
    'is_archived': isArchived,
  };

  factory EmployeePayout.fromMap(Map<String, dynamic> map) => EmployeePayout(
    id: map['id']?.toString() ?? '',
    employeeName: map['employee_name'] ?? '',
    amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
    date: map['date'] != null
        ? DateTime.tryParse(map['date']) ?? DateTime.now()
        : DateTime.now(),
    paymentMethod: map['payment_method'] ?? 'Cash',
    referenceNumber: map['reference_number'] ?? '',
    notes: map['notes'] ?? '',
    payoutType: map['payout_type'] ?? 'Commission Payout',
    paidServiceNames: (map['paid_service_names'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [],
    paidJobCount: (map['paid_job_count'] as num?)?.toInt() ?? 0,
    isArchived: map['is_archived'] == true,
  );
}
