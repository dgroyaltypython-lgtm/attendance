class SalarySummary {
  const SalarySummary({
    required this.daysInMonth,
    required this.presentDays,
    required this.halfDays,
    required this.paidLeaveDays,
    required this.unpaidLeaveDays,
    required this.overtimeMinutes,
    required this.advanceTotal,
    required this.basePay,
    required this.overtimePay,
  });

  final int daysInMonth;
  final int presentDays;
  final int halfDays;
  final int paidLeaveDays;
  final int unpaidLeaveDays;
  final int overtimeMinutes;
  final double advanceTotal;
  final double basePay;
  final double overtimePay;

  double get paidDays => presentDays + (halfDays * 0.5) + paidLeaveDays;
  double get grossPay => basePay + overtimePay;
  double get netPay => grossPay - advanceTotal;
}
