import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../data/app_database.dart';
import '../models/employee.dart';
import '../models/salary_summary.dart';
import 'salary_calculator.dart';

class ReportService {
  ReportService._();
  static final ReportService instance = ReportService._();

  Future<Directory> _exportDirectory() async {
    final root = await getApplicationDocumentsDirectory();
    final directory = Directory(p.join(root.path, 'CoastalPearlExports'));
    if (!await directory.exists()) await directory.create(recursive: true);
    return directory;
  }

  Future<File> exportAttendanceCsv(DateTime month) async {
    final rows = await AppDatabase.instance.getAttendanceReportRows(
      month.year,
      month.month,
    );
    final output = <List<Object?>>[
      [
        'Date',
        'Employee',
        'Role',
        'Shift',
        'Status',
        'Check In',
        'Check Out',
        'Overtime Minutes',
        'Reason',
        'Paid Leave',
      ],
    ];
    for (final row in rows) {
      output.add([
        row['work_date'],
        row['employee_name'],
        row['employee_role'],
        row['employee_shift'],
        _statusLabel(row['status'] as String),
        _csvTime(row['check_in'] as String?),
        _csvTime(row['check_out'] as String?),
        row['overtime_minutes'],
        row['reason'],
        (row['leave_paid'] as int? ?? 0) == 1 ? 'Yes' : 'No',
      ]);
    }
    final content = output.map((row) => row.map(_csvCell).join(',')).join('\r\n');
    final directory = await _exportDirectory();
    final file = File(p.join(directory.path, 'attendance_${_monthKey(month)}.csv'));
    return file.writeAsString('\uFEFF$content', flush: true);
  }

  Future<File> exportPayrollCsv(DateTime month) async {
    final employees = await AppDatabase.instance.getEmployees(activeOnly: false);
    final output = <List<Object?>>[
      [
        'Employee',
        'Role',
        'Salary Basis',
        'Base Salary',
        'Present Days',
        'Half Days',
        'Paid Leave Days',
        'Unpaid Leave Days',
        'Overtime Hours',
        'Overtime Pay',
        'Advances',
        'Gross Pay',
        'Net Pay',
      ],
    ];
    for (final employee in employees) {
      final attendance = await AppDatabase.instance.getAttendanceForMonth(month.year, month.month, employeeId: employee.id);
      final advances = await AppDatabase.instance.getAdvancesForMonth(month.year, month.month, employeeId: employee.id);
      if (!employee.isActive && attendance.isEmpty && advances.isEmpty) continue;
      final summary = SalaryCalculator.calculate(employee: employee, month: month, attendance: attendance, advances: advances);
      output.add([
        employee.name,
        employee.role,
        employee.salaryType == 'monthly' ? 'Monthly' : 'Daily',
        employee.baseSalary.toStringAsFixed(2),
        summary.presentDays,
        summary.halfDays,
        summary.paidLeaveDays,
        summary.unpaidLeaveDays,
        (summary.overtimeMinutes / 60).toStringAsFixed(2),
        summary.overtimePay.toStringAsFixed(2),
        summary.advanceTotal.toStringAsFixed(2),
        summary.grossPay.toStringAsFixed(2),
        summary.netPay.toStringAsFixed(2),
      ]);
    }
    final content = output.map((row) => row.map(_csvCell).join(',')).join('\r\n');
    final directory = await _exportDirectory();
    final file = File(p.join(directory.path, 'payroll_${_monthKey(month)}.csv'));
    return file.writeAsString('\uFEFF$content', flush: true);
  }


  Future<File> exportAdvanceCsv(DateTime month) async {
    final rows = await AppDatabase.instance.getAdvanceReportRows(month.year, month.month);
    final output = <List<Object?>>[
      ['Date', 'Employee', 'Amount', 'Reason'],
      ...rows.map((row) => [
            row['advance_date'],
            row['employee_name'],
            (row['amount'] as num).toStringAsFixed(2),
            row['reason'],
          ]),
    ];
    final content = output.map((row) => row.map(_csvCell).join(',')).join('\r\n');
    final directory = await _exportDirectory();
    final file = File(p.join(directory.path, 'advances_${_monthKey(month)}.csv'));
    return file.writeAsString('\uFEFF$content', flush: true);
  }

  Future<File> exportAdvancePdf(DateTime month) async {
    final rows = await AppDatabase.instance.getAdvanceReportRows(month.year, month.month);
    final total = rows.fold<double>(0, (sum, row) => sum + (row['amount'] as num).toDouble());
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(30),
        build: (context) => [
          _pdfHeader('Salary Advance Register', month),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: const ['Date', 'Employee', 'Reason', 'Amount'],
            data: rows.map((row) => [
              row['advance_date']?.toString() ?? '',
              row['employee_name']?.toString() ?? '',
              row['reason']?.toString() ?? '',
              _pdfMoney((row['amount'] as num).toDouble()),
            ]).toList(),
            headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF123E46)),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 8),
            oddRowDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF2F7F6)),
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.4),
          ),
          pw.SizedBox(height: 16),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text('Total advances: ${_pdfMoney(total)}',
                style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: const PdfColor.fromInt(0xFF123E46))),
          ),
          pw.SizedBox(height: 14),
          pw.Text('Generated by Coastal Pearl Staff • Aare Ware, Ratnagiri',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
        ],
      ),
    );
    final directory = await _exportDirectory();
    final file = File(p.join(directory.path, 'advances_${_monthKey(month)}.pdf'));
    return file.writeAsBytes(await document.save(), flush: true);
  }

  Future<File> exportAttendancePdf(DateTime month) async {
    final rows = await AppDatabase.instance.getAttendanceReportRows(
      month.year,
      month.month,
    );
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          _pdfHeader('Attendance Register', month),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Date',
              'Employee',
              'Role',
              'Shift',
              'Status',
              'In',
              'Out',
              'OT (min)',
              'Reason',
            ],
            data: rows
                .map((row) => [
                      row['work_date']?.toString() ?? '',
                      row['employee_name']?.toString() ?? '',
                      row['employee_role']?.toString() ?? '',
                      row['employee_shift']?.toString() ?? '',
                      _statusLabel(row['status'] as String),
                      _csvTime(row['check_in'] as String?),
                      _csvTime(row['check_out'] as String?),
                      row['overtime_minutes']?.toString() ?? '0',
                      row['reason']?.toString() ?? '',
                    ])
                .toList(),
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
              fontSize: 8,
            ),
            headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF123E46)),
            cellStyle: const pw.TextStyle(fontSize: 7.5),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 6),
            rowDecoration: const pw.BoxDecoration(color: PdfColors.white),
            oddRowDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF2F7F6)),
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.4),
          ),
          pw.SizedBox(height: 12),
          pw.Text('Generated by Coastal Pearl Staff • Aare Ware, Ratnagiri',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
        ],
      ),
    );
    final directory = await _exportDirectory();
    final file = File(p.join(directory.path, 'attendance_${_monthKey(month)}.pdf'));
    return file.writeAsBytes(await document.save(), flush: true);
  }


  Future<File> exportPayrollPdf(DateTime month) async {
    final employees = await AppDatabase.instance.getEmployees(activeOnly: false);
    final payrollRows = <List<String>>[];
    var totalGross = 0.0;
    var totalAdvances = 0.0;
    var totalNet = 0.0;
    for (final employee in employees) {
      final attendance = await AppDatabase.instance.getAttendanceForMonth(month.year, month.month, employeeId: employee.id);
      final advances = await AppDatabase.instance.getAdvancesForMonth(month.year, month.month, employeeId: employee.id);
      if (!employee.isActive && attendance.isEmpty && advances.isEmpty) continue;
      final summary = SalaryCalculator.calculate(employee: employee, month: month, attendance: attendance, advances: advances);
      totalGross += summary.grossPay;
      totalAdvances += summary.advanceTotal;
      totalNet += summary.netPay;
      payrollRows.add([
        employee.name,
        employee.role,
        summary.paidDays.toStringAsFixed(1),
        (summary.overtimeMinutes / 60).toStringAsFixed(2),
        _pdfMoney(summary.grossPay),
        _pdfMoney(summary.advanceTotal),
        _pdfMoney(summary.netPay),
      ]);
    }
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          _pdfHeader('Monthly Payroll Register', month),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: const ['Employee', 'Role', 'Paid Days', 'OT Hours', 'Gross Pay', 'Advances', 'Net Pay'],
            data: payrollRows,
            headerStyle: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF123E46)),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 7),
            oddRowDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF2F7F6)),
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.4),
          ),
          pw.SizedBox(height: 18),
          pw.Container(
            padding: const pw.EdgeInsets.all(13),
            decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFEAF4F1)),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _summaryPdfMetric('Gross payroll', _pdfMoney(totalGross)),
                _summaryPdfMetric('Advances', _pdfMoney(totalAdvances)),
                _summaryPdfMetric('Net payable', _pdfMoney(totalNet)),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Text('Generated by Coastal Pearl Staff • Aare Ware, Ratnagiri',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
        ],
      ),
    );
    final directory = await _exportDirectory();
    final file = File(p.join(directory.path, 'payroll_${_monthKey(month)}.pdf'));
    return file.writeAsBytes(await document.save(), flush: true);
  }

  Future<File> createPayslipPdf(Employee employee, DateTime month) async {
    final summary = await _salaryFor(employee, month);
    final document = pw.Document();
    final monthName = DateFormat('MMMM yyyy').format(month);
    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(34),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Container(
              padding: const pw.EdgeInsets.all(18),
              decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF123E46)),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('COASTAL PEARL',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        letterSpacing: 1.5,
                      )),
                  pw.SizedBox(height: 4),
                  pw.Text('Aare Ware, Ratnagiri, Maharashtra',
                      style: const pw.TextStyle(color: PdfColors.white, fontSize: 9)),
                  pw.SizedBox(height: 15),
                  pw.Text('SALARY PAY SLIP',
                      style: pw.TextStyle(
                        color: PdfColor.fromInt(0xFFE5C58A),
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        letterSpacing: 1.2,
                      )),
                  pw.Text(monthName,
                      style: const pw.TextStyle(color: PdfColors.white, fontSize: 10)),
                ],
              ),
            ),
            pw.SizedBox(height: 22),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(child: _detailBlock('EMPLOYEE', employee.name)),
                pw.Expanded(child: _detailBlock('DESIGNATION', employee.role)),
              ],
            ),
            pw.SizedBox(height: 8),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(child: _detailBlock('SHIFT', employee.shiftName)),
                pw.Expanded(
                  child: _detailBlock(
                    'SALARY BASIS',
                    employee.salaryType == 'monthly' ? 'Monthly' : 'Daily',
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 24),
            pw.Text('ATTENDANCE SUMMARY',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: const PdfColor.fromInt(0xFF123E46),
                )),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headers: const ['Present', 'Half Day', 'Paid Leave', 'Unpaid Leave', 'Paid Days', 'Overtime'],
              data: [[
                summary.presentDays.toString(),
                summary.halfDays.toString(),
                summary.paidLeaveDays.toString(),
                summary.unpaidLeaveDays.toString(),
                summary.paidDays.toStringAsFixed(1),
                '${(summary.overtimeMinutes / 60).toStringAsFixed(2)} hrs',
              ]],
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 8,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF24777A)),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellAlignment: pw.Alignment.center,
              cellPadding: const pw.EdgeInsets.all(8),
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.4),
            ),
            pw.SizedBox(height: 22),
            pw.Text('EARNINGS & DEDUCTIONS',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: const PdfColor.fromInt(0xFF123E46),
                )),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headers: const ['Description', 'Amount'],
              data: [
                ['Basic salary (attendance-adjusted)', _pdfMoney(summary.basePay)],
                ['Overtime pay', _pdfMoney(summary.overtimePay)],
                ['Gross earnings', _pdfMoney(summary.grossPay)],
                ['Less: advances', '- ${_pdfMoney(summary.advanceTotal)}'],
                ['NET PAYABLE', _pdfMoney(summary.netPay)],
              ],
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 9,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF24777A)),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellPadding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              columnWidths: {
                0: const pw.FlexColumnWidth(3),
                1: const pw.FlexColumnWidth(1.3),
              },
              cellAlignments: {1: pw.Alignment.centerRight},
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.4),
            ),
            pw.Spacer(),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('This is a computer-generated salary statement.',
                        style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
                    pw.Text('Please verify the details with the restaurant office.',
                        style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
                  ],
                ),
                pw.Column(
                  children: [
                    pw.Container(width: 130, height: 1, color: PdfColors.grey600),
                    pw.SizedBox(height: 5),
                    pw.Text('Authorised Signature', style: const pw.TextStyle(fontSize: 8)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
    final directory = await _exportDirectory();
    final safeName = employee.name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final employeeRef = employee.id?.toString() ?? 'staff';
    final fileLabel = safeName.isEmpty ? 'employee' : safeName;
    final file = File(p.join(
      directory.path,
      'payslip_${employeeRef}_${fileLabel}_${_monthKey(month)}.pdf',
    ));
    return file.writeAsBytes(await document.save(), flush: true);
  }

  Future<SalarySummary> _salaryFor(Employee employee, DateTime month) async {
    final attendance = await AppDatabase.instance.getAttendanceForMonth(
      month.year,
      month.month,
      employeeId: employee.id,
    );
    final advances = await AppDatabase.instance.getAdvancesForMonth(
      month.year,
      month.month,
      employeeId: employee.id,
    );
    return SalaryCalculator.calculate(
      employee: employee,
      month: month,
      attendance: attendance,
      advances: advances,
    );
  }

  pw.Widget _pdfHeader(String title, DateTime month) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('COASTAL PEARL',
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
                color: const PdfColor.fromInt(0xFF123E46),
                letterSpacing: 1.3,
              )),
          pw.Text('Aare Ware, Ratnagiri, Maharashtra',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
          pw.SizedBox(height: 10),
          pw.Text(title,
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.Text(DateFormat('MMMM yyyy').format(month),
              style: const pw.TextStyle(fontSize: 9)),
        ],
      );


  pw.Widget _summaryPdfMetric(String label, String value) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
          pw.SizedBox(height: 4),
          pw.Text(value, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: const PdfColor.fromInt(0xFF123E46))),
        ],
      );

  pw.Widget _detailBlock(String label, String value) => pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 8, top: 8),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label,
                style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
            pw.SizedBox(height: 3),
            pw.Text(value,
                style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
          ],
        ),
      );

  String _monthKey(DateTime month) =>
      '${month.year}_${month.month.toString().padLeft(2, '0')}';

  String _statusLabel(String value) => switch (value) {
        'present' => 'Present',
        'half_day' => 'Half Day',
        'leave' => 'Leave',
        _ => value,
      };

  String _csvTime(String? value) => value == null || value.isEmpty
      ? ''
      : DateFormat('hh:mm a').format(DateTime.parse(value).toLocal());

  String _csvCell(Object? value) {
    final text = value?.toString() ?? '';
    final escaped = text.replaceAll('"', '""');
    return '"$escaped"';
  }

  String _pdfMoney(double value) => 'Rs. ${value.toStringAsFixed(2)}';
}
