import '../models/advance_entry.dart';
import '../models/attendance.dart';
import '../models/employee.dart';
import '../models/salary_summary.dart';

class SalaryCalculator {
  const SalaryCalculator._();

  static SalarySummary calculate({
    required Employee employee,
    required DateTime month,
    required List<AttendanceRecord> attendance,
    required List<AdvanceEntry> advances,
  }) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    var presentDays = 0;
    var halfDays = 0;
    var paidLeaveDays = 0;
    var unpaidLeaveDays = 0;
    var overtimeMinutes = 0;

    for (final item in attendance) {
      switch (item.status) {
        case 'present':
          if (item.checkIn != null || item.checkOut != null) presentDays++;
          break;
        case 'half_day':
          halfDays++;
          break;
        case 'leave':
          if (item.leavePaid) {
            paidLeaveDays++;
          } else {
            unpaidLeaveDays++;
          }
          break;
      }
      overtimeMinutes += item.overtimeMinutes;
    }

    final paidDays = presentDays + (halfDays * 0.5) + paidLeaveDays;
    final basePay = employee.salaryType == 'monthly'
        ? employee.baseSalary * paidDays / daysInMonth
        : employee.baseSalary * paidDays;
    final overtimePay = (overtimeMinutes / 60) * employee.overtimeRate;
    final advanceTotal = advances.fold<double>(
      0,
      (sum, item) => sum + item.amount,
    );

    return SalarySummary(
      daysInMonth: daysInMonth,
      presentDays: presentDays,
      halfDays: halfDays,
      paidLeaveDays: paidLeaveDays,
      unpaidLeaveDays: unpaidLeaveDays,
      overtimeMinutes: overtimeMinutes,
      advanceTotal: advanceTotal,
      basePay: basePay,
      overtimePay: overtimePay,
    );
  }
}
