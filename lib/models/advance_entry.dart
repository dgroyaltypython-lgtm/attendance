class AdvanceEntry {
  const AdvanceEntry({
    this.id,
    required this.employeeId,
    required this.amount,
    required this.date,
    required this.reason,
  });

  final int? id;
  final int employeeId;
  final double amount;
  final String date;
  final String reason;

  Map<String, Object?> toMap() => {
        'id': id,
        'employee_id': employeeId,
        'amount': amount,
        'advance_date': date,
        'reason': reason,
      };

  factory AdvanceEntry.fromMap(Map<String, Object?> map) => AdvanceEntry(
        id: map['id'] as int?,
        employeeId: map['employee_id'] as int,
        amount: (map['amount'] as num).toDouble(),
        date: map['advance_date'] as String,
        reason: (map['reason'] as String?) ?? '',
      );
}
