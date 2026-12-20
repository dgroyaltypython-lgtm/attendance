import 'package:flutter_test/flutter_test.dart';
import 'package:coastal_pearl_staff/models/advance_entry.dart';
import 'package:coastal_pearl_staff/models/attendance.dart';
import 'package:coastal_pearl_staff/models/employee.dart';
import 'package:coastal_pearl_staff/services/salary_calculator.dart';

void main() {
  group('SalaryCalculator', () {
    test('prorates monthly salary and adds overtime before advance deduction', () {
      const employee = Employee(
        id: 1,
        name: 'Test Employee',
        role: 'Waiter',
        shiftName: 'General',
        shiftStart: '10:00',
        shiftEnd: '18:00',
        salaryType: 'monthly',
        baseSalary: 30000,
        overtimeRate: 100,
        standardHours: 8,
      );
      final attendance = [
        for (var day = 1; day <= 20; day++)
          AttendanceRecord(
            employeeId: 1,
            workDate: '2026-12-${day.toString().padLeft(2, '0')}',
            status: 'present',
            checkIn: '2026-12-${day.toString().padLeft(2, '0')}T10:00:00',
            overtimeMinutes: day == 20 ? 120 : 0,
          ),
        const AttendanceRecord(
          employeeId: 1,
          workDate: '2026-12-21',
          status: 'half_day',
          reason: 'Personal work',
        ),
        const AttendanceRecord(
          employeeId: 1,
          workDate: '2026-12-22',
          status: 'half_day',
          reason: 'Late arrival',
        ),
        const AttendanceRecord(
          employeeId: 1,
          workDate: '2026-12-23',
          status: 'leave',
          reason: 'Approved leave',
          leavePaid: true,
        ),
        const AttendanceRecord(
          employeeId: 1,
          workDate: '2026-12-24',
          status: 'leave',
          reason: 'Unpaid leave',
          leavePaid: false,
        ),
      ];
      const advances = [
        AdvanceEntry(employeeId: 1, amount: 1000, date: '2026-12-05', reason: 'Advance'),
      ];

      final result = SalaryCalculator.calculate(
        employee: employee,
        month: DateTime(2026, 12),
        attendance: attendance,
        advances: advances,
      );

      expect(result.daysInMonth, 31);
      expect(result.paidDays, 22);
      expect(result.basePay, closeTo(30000 * 22 / 31, 0.001));
      expect(result.overtimePay, 200);
      expect(result.advanceTotal, 1000);
      expect(result.netPay, closeTo((30000 * 22 / 31) + 200 - 1000, 0.001));
    });

    test('daily wage uses paid days rather than calendar-day proration', () {
      const employee = Employee(
        id: 2,
        name: 'Daily Staff',
        role: 'Steward',
        shiftName: 'Evening',
        shiftStart: '16:00',
        shiftEnd: '00:00',
        salaryType: 'daily',
        baseSalary: 700,
        overtimeRate: 50,
        standardHours: 8,
      );
      final result = SalaryCalculator.calculate(
        employee: employee,
        month: DateTime(2026, 12),
        attendance: const [
          AttendanceRecord(employeeId: 2, workDate: '2026-12-01', status: 'present', checkIn: '2026-12-01T16:00:00'),
          AttendanceRecord(employeeId: 2, workDate: '2026-12-02', status: 'half_day'),
        ],
        advances: const [],
      );
      expect(result.paidDays, 1.5);
      expect(result.basePay, 1050);
    });
  });
}
