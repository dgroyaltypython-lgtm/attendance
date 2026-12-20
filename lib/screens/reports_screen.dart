import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../services/report_service.dart';
import '../widgets.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  String? _working;

  void _moveMonth(int delta) => setState(() => _month = DateTime(_month.year, _month.month + delta));

  Future<void> _generate(String key, Future<dynamic> Function(DateTime) builder, String shareTitle) async {
    setState(() => _working = key);
    try {
      final file = await builder(_month);
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path)],
        title: shareTitle,
        text: '$shareTitle • ${DateFormat('MMMM yyyy').format(_month)} • Coastal Pearl, Aare Ware, Ratnagiri.',
      ));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not export report: $error')));
    } finally {
      if (mounted) setState(() => _working = null);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        children: [
          const Text('Reports & exports', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Create monthly registers and share them from your phone', style: TextStyle(color: Colors.white.withValues(alpha: 0.61), fontSize: 11.5)),
          const SizedBox(height: 18),
          GlassPanel(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            radius: 17,
            child: Row(
              children: [
                IconButton(onPressed: () => _moveMonth(-1), icon: const Icon(Icons.chevron_left_rounded, color: Colors.white)),
                Expanded(child: Text(DateFormat('MMMM yyyy').format(_month), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800))),
                IconButton(onPressed: () => _moveMonth(1), icon: const Icon(Icons.chevron_right_rounded, color: Colors.white)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionTitle('Attendance register'),
          const SizedBox(height: 10),
          _ExportCard(
            icon: Icons.table_view_rounded,
            title: 'Attendance report • CSV',
            description: 'Employee, shift, attendance status, punch times, overtime and reasons.',
            action: 'Export CSV',
            busy: _working == 'attendance_csv',
            onTap: _working == null ? () => _generate('attendance_csv', ReportService.instance.exportAttendanceCsv, 'Attendance CSV report') : null,
          ),
          const SizedBox(height: 10),
          _ExportCard(
            icon: Icons.picture_as_pdf_rounded,
            title: 'Attendance register • PDF',
            description: 'A clean, printable monthly attendance register for restaurant records.',
            action: 'Export PDF',
            busy: _working == 'attendance_pdf',
            onTap: _working == null ? () => _generate('attendance_pdf', ReportService.instance.exportAttendancePdf, 'Attendance PDF report') : null,
          ),
          const SizedBox(height: 20),
          const SectionTitle('Salary & payroll register'),
          const SizedBox(height: 10),
          _ExportCard(
            icon: Icons.table_chart_rounded,
            title: 'Payroll summary • CSV',
            description: 'Base pay, paid days, half-days, leave, overtime, advances and net salary.',
            action: 'Export CSV',
            busy: _working == 'payroll_csv',
            onTap: _working == null ? () => _generate('payroll_csv', ReportService.instance.exportPayrollCsv, 'Payroll CSV report') : null,
          ),
          const SizedBox(height: 10),
          _ExportCard(
            icon: Icons.receipt_long_rounded,
            title: 'Payroll register • PDF',
            description: 'A manager-friendly PDF with monthly gross pay, advances and net payable totals.',
            action: 'Export PDF',
            busy: _working == 'payroll_pdf',
            onTap: _working == null ? () => _generate('payroll_pdf', ReportService.instance.exportPayrollPdf, 'Payroll PDF report') : null,
          ),
          const SizedBox(height: 20),
          const SectionTitle('Salary advance register'),
          const SizedBox(height: 10),
          _ExportCard(
            icon: Icons.table_rows_rounded,
            title: 'Advance details • CSV',
            description: 'Employee, advance date, amount and reason for each advance entry.',
            action: 'Export CSV',
            busy: _working == 'advances_csv',
            onTap: _working == null ? () => _generate('advances_csv', ReportService.instance.exportAdvanceCsv, 'Salary advances CSV') : null,
          ),
          const SizedBox(height: 10),
          _ExportCard(
            icon: Icons.receipt_long_outlined,
            title: 'Advance register • PDF',
            description: 'Printable monthly advance register with reasons and total deductions.',
            action: 'Export PDF',
            busy: _working == 'advances_pdf',
            onTap: _working == null ? () => _generate('advances_pdf', ReportService.instance.exportAdvancePdf, 'Salary advances PDF') : null,
          ),
          const SizedBox(height: 20),
          GlassPanel(
            padding: const EdgeInsets.all(15),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded, color: champagne, size: 20),
                const SizedBox(width: 11),
                Expanded(
                  child: Text('After export, Android opens the share sheet. Choose WhatsApp to send the file to an employee, manager or accountant. You can also save it to your phone or share it through another app.', style: TextStyle(color: Colors.white.withValues(alpha: 0.70), fontSize: 11, height: 1.5)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text('Reports are generated from the data currently stored on this device.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: 0.40), fontSize: 10)),
        ],
      );
}

class _ExportCard extends StatelessWidget {
  const _ExportCard({required this.icon, required this.title, required this.description, required this.action, required this.busy, required this.onTap});
  final IconData icon;
  final String title;
  final String description;
  final String action;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GlassPanel(
        padding: const EdgeInsets.all(15),
        radius: 18,
        child: Row(
          children: [
            Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(color: aqua.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: aqua, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  Text(description, style: TextStyle(color: Colors.white.withValues(alpha: 0.56), fontSize: 10, height: 1.4)),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: onTap,
                      icon: busy
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: aqua))
                          : const Icon(Icons.ios_share_rounded, size: 15),
                      label: Text(busy ? 'Preparing...' : action),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
