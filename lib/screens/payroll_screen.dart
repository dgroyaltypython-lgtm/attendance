import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../data/app_database.dart';
import '../models/advance_entry.dart';
import '../models/employee.dart';
import '../models/salary_summary.dart';
import '../services/formatters.dart';
import '../services/report_service.dart';
import '../services/salary_calculator.dart';
import '../widgets.dart';

class _PayrollLine {
  const _PayrollLine(this.employee, this.summary);
  final Employee employee;
  final SalarySummary summary;
}

class PayrollScreen extends StatefulWidget {
  const PayrollScreen({super.key});

  @override
  State<PayrollScreen> createState() => _PayrollScreenState();
}

class _PayrollScreenState extends State<PayrollScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  late Future<List<_PayrollLine>> _payrollFuture;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    _payrollFuture = _loadPayroll();
  }

  Future<List<_PayrollLine>> _loadPayroll() async {
    final employees = await AppDatabase.instance.getEmployees(activeOnly: false);
    final lines = <_PayrollLine>[];
    for (final employee in employees) {
      final attendance = await AppDatabase.instance.getAttendanceForMonth(
        _month.year,
        _month.month,
        employeeId: employee.id,
      );
      final advances = await AppDatabase.instance.getAdvancesForMonth(
        _month.year,
        _month.month,
        employeeId: employee.id,
      );
      if (!employee.isActive && attendance.isEmpty && advances.isEmpty) continue;
      lines.add(_PayrollLine(
        employee,
        SalaryCalculator.calculate(
          employee: employee,
          month: _month,
          attendance: attendance,
          advances: advances,
        ),
      ));
    }
    return lines;
  }

  void _reload() => setState(() => _payrollFuture = _loadPayroll());

  void _moveMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      _payrollFuture = _loadPayroll();
    });
  }

  Future<void> _sharePayslip(_PayrollLine line) async {
    setState(() => _sharing = true);
    try {
      final file = await ReportService.instance.createPayslipPdf(line.employee, _month);
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path)],
        text: 'Salary payslip for ${line.employee.name} • ${DateFormat('MMMM yyyy').format(_month)} • Coastal Pearl, Aare Ware.',
        title: 'Share salary payslip',
      ));
    } catch (error) {
      _message('Could not create payslip: $error');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _addAdvance(List<Employee> employees) async {
    if (employees.isEmpty) return;
    final result = await showDialog<AdvanceEntry>(
      context: context,
      builder: (context) => _AdvanceDialog(employees: employees, month: _month),
    );
    if (result == null || !mounted) return;
    try {
      await AppDatabase.instance.addAdvance(result);
      if (!mounted) return;
      _reload();
      _message('Advance recorded. It will be deducted in this month’s payroll.');
    } catch (error) {
      _message('Could not save advance: $error');
    }
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<_PayrollLine>>(
        future: _payrollFuture,
        builder: (context, snapshot) {
          final lines = snapshot.data ?? [];
          final totalNet = lines.fold<double>(0, (sum, line) => sum + line.summary.netPay);
          final totalAdvances = lines.fold<double>(0, (sum, line) => sum + line.summary.advanceTotal);
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            children: [
              const Text('Salary & payroll', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('Automatic attendance-based monthly salary calculation', style: TextStyle(color: Colors.white.withValues(alpha: 0.61), fontSize: 11.5)),
              const SizedBox(height: 17),
              GlassPanel(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                radius: 17,
                child: Row(
                  children: [
                    IconButton(onPressed: () => _moveMonth(-1), icon: const Icon(Icons.chevron_left_rounded, color: Colors.white)),
                    Expanded(child: Text(DateFormat('MMMM yyyy').format(_month), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800))),
                    IconButton(onPressed: () => _moveMonth(1), icon: const Icon(Icons.chevron_right_rounded, color: Colors.white)),
                  ],
                ),
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  Expanded(child: MetricCard(label: 'Total net payable', value: money(totalNet), icon: Icons.account_balance_wallet_outlined, note: 'PAYROLL')),
                  const SizedBox(width: 10),
                  Expanded(child: MetricCard(label: 'Advances to recover', value: money(totalAdvances), icon: Icons.payments_outlined, note: 'DEDUCTIONS')),
                ],
              ),
              const SizedBox(height: 19),
              SectionTitle(
                'Employee payroll',
                trailing: TextButton.icon(
                  onPressed: snapshot.hasData && lines.any((e) => e.employee.isActive) ? () => _addAdvance(lines.where((e) => e.employee.isActive).map((e) => e.employee).toList()) : null,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Add advance'),
                ),
              ),
              const SizedBox(height: 10),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator(color: aqua)))
              else if (lines.isEmpty)
                const EmptyState(icon: Icons.payments_outlined, title: 'Payroll will appear here', description: 'Add employee profiles and record attendance to calculate salaries for the selected month.')
              else
                ...lines.map((line) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _PayrollCard(
                        line: line,
                        sharing: _sharing,
                        onPayslip: () => _sharePayslip(line),
                      ),
                    )),
              const SizedBox(height: 8),
              Text('Calculation: base pay + overtime − advances. Paid leave counts as 1 day, half-day counts as 0.5 day, unpaid leave counts as 0 days.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: 0.45), fontSize: 10, height: 1.5)),
            ],
          );
        },
      );
}

class _PayrollCard extends StatelessWidget {
  const _PayrollCard({required this.line, required this.sharing, required this.onPayslip});
  final _PayrollLine line;
  final bool sharing;
  final VoidCallback onPayslip;

  @override
  Widget build(BuildContext context) {
    final employee = line.employee;
    final summary = line.summary;
    return GlassPanel(
      padding: const EdgeInsets.all(15),
      radius: 19,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: champagne.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(14)),
                child: const Icon(Icons.person_outline_rounded, color: champagne),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(employee.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                    const SizedBox(height: 3),
                    Text('${employee.role}  •  ${employee.salaryType == 'monthly' ? 'Monthly' : 'Daily'}${employee.isActive ? '' : '  •  Archived'}', style: TextStyle(color: Colors.white.withValues(alpha: 0.58), fontSize: 10.5)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('NET PAY', style: TextStyle(color: Colors.white.withValues(alpha: 0.47), fontSize: 8, letterSpacing: 1.2)),
                  const SizedBox(height: 4),
                  Text(money(summary.netPay), style: const TextStyle(color: champagne, fontSize: 15, fontWeight: FontWeight.w800)),
                ],
              ),
            ],
          ),
          const SoftDivider(),
          Row(
            children: [
              Expanded(child: _PayrollStat(label: 'Paid days', value: summary.paidDays.toStringAsFixed(1))),
              Expanded(child: _PayrollStat(label: 'Present', value: '${summary.presentDays}')),
              Expanded(child: _PayrollStat(label: 'Half days', value: '${summary.halfDays}')),
              Expanded(child: _PayrollStat(label: 'OT hours', value: (summary.overtimeMinutes / 60).toStringAsFixed(1))),
            ],
          ),
          const SizedBox(height: 13),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.055), borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                _AmountLine(label: 'Attendance-adjusted base pay', amount: summary.basePay),
                const SizedBox(height: 6),
                _AmountLine(label: 'Overtime earnings', amount: summary.overtimePay),
                const SizedBox(height: 6),
                _AmountLine(label: 'Advances deducted', amount: -summary.advanceTotal, negative: true),
                const SoftDivider(),
                _AmountLine(label: 'Gross earnings', amount: summary.grossPay, bold: true),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: sharing ? null : onPayslip,
              icon: const Icon(Icons.picture_as_pdf_rounded, size: 17),
              label: Text(sharing ? 'Preparing payslip...' : 'Generate & share PDF payslip'),
              style: OutlinedButton.styleFrom(
                foregroundColor: aqua,
                side: BorderSide(color: aqua.withValues(alpha: 0.36)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PayrollStat extends StatelessWidget {
  const _PayrollStat({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(label, textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: 0.49), fontSize: 8.5)),
        ],
      );
}

class _AmountLine extends StatelessWidget {
  const _AmountLine({required this.label, required this.amount, this.negative = false, this.bold = false});
  final String label;
  final double amount;
  final bool negative;
  final bool bold;
  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: Text(label, style: TextStyle(color: Colors.white.withValues(alpha: bold ? 0.90 : 0.60), fontSize: bold ? 10.5 : 9.5, fontWeight: bold ? FontWeight.w800 : FontWeight.w500))),
          Text('${negative ? '- ' : ''}${money(amount.abs())}', style: TextStyle(color: negative ? const Color(0xFFFFB2A8) : Colors.white, fontSize: bold ? 11 : 10, fontWeight: FontWeight.w700)),
        ],
      );
}

class _AdvanceDialog extends StatefulWidget {
  const _AdvanceDialog({required this.employees, required this.month});
  final List<Employee> employees;
  final DateTime month;
  @override
  State<_AdvanceDialog> createState() => _AdvanceDialogState();
}

class _AdvanceDialogState extends State<_AdvanceDialog> {
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  int? _employeeId;
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    _employeeId = widget.employees.first.id;
    final now = DateTime.now();
    final lastDay = DateTime(widget.month.year, widget.month.month + 1, 0).day;
    _date = DateTime(widget.month.year, widget.month.month, now.day > lastDay ? lastDay : now.day);
  }

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: deepTeal,
        title: const Text('Record salary advance', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                initialValue: _employeeId,
                dropdownColor: deepTeal,
                style: const TextStyle(color: Colors.white),
                decoration: glassInput('Employee'),
                items: widget.employees.map((employee) => DropdownMenuItem(value: employee.id, child: Text(employee.name))).toList(),
                onChanged: (value) => setState(() => _employeeId = value),
              ),
              const SizedBox(height: 12),
              TextField(controller: _amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), style: const TextStyle(color: Colors.white), decoration: glassInput('Advance amount (Rs.)')),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime(widget.month.year, widget.month.month, 1),
                    lastDate: DateTime(widget.month.year, widget.month.month + 1, 0),
                    builder: (context, child) => Theme(data: Theme.of(context).copyWith(colorScheme: const ColorScheme.dark(primary: champagne, surface: deepTeal, onSurface: Colors.white)), child: child!),
                  );
                  if (picked != null && mounted) setState(() => _date = picked);
                },
                icon: const Icon(Icons.calendar_month_rounded, size: 17),
                label: Text('Advance date: ${DateFormat('dd MMM yyyy').format(_date)}'),
              ),
              const SizedBox(height: 12),
              TextField(controller: _reason, maxLines: 2, style: const TextStyle(color: Colors.white), decoration: glassInput('Reason / note', hint: 'Personal advance, emergency...')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final amount = double.tryParse(_amount.text.trim());
              if (_employeeId == null || amount == null || amount <= 0 || _reason.text.trim().isEmpty) return;
              Navigator.pop(
                context,
                AdvanceEntry(
                  employeeId: _employeeId!,
                  amount: amount,
                  date: AppDatabase.dateKey(_date),
                  reason: _reason.text.trim(),
                ),
              );
            },
            child: const Text('Save advance'),
          ),
        ],
      );
}
