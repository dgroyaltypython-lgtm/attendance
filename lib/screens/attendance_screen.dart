import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../data/app_database.dart';
import '../models/attendance.dart';
import '../models/employee.dart';
import '../services/formatters.dart';
import '../services/photo_service.dart';
import '../widgets.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  late Future<List<Employee>> _employeesFuture;
  Future<AttendanceRecord?>? _recordFuture;
  int? _selectedEmployeeId;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _employeesFuture = AppDatabase.instance.getEmployees();
  }

  void _reloadRecord() {
    final id = _selectedEmployeeId;
    if (id == null) return;
    setState(() => _recordFuture = AppDatabase.instance.getCurrentAttendance(id));
  }

  Future<void> _checkIn(Employee employee) async {
    setState(() => _busy = true);
    try {
      final photoPath = await PhotoService.instance.captureAndSave();
      if (!mounted || photoPath == null) return;
      final at = DateTime.now();
      await AppDatabase.instance.recordCheckIn(
        employeeId: employee.id!,
        at: at,
        photoPath: photoPath,
      );
      if (!mounted) return;
      _showMessage('Check-in saved at ${DateFormat('hh:mm a').format(at)}.');
      _reloadRecord();
    } catch (error) {
      _showMessage(error.toString().replaceFirst('Bad state: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkOut(Employee employee) async {
    setState(() => _busy = true);
    try {
      final photoPath = await PhotoService.instance.captureAndSave();
      if (!mounted || photoPath == null) return;
      final at = DateTime.now();
      final overtime = await AppDatabase.instance.recordCheckOut(
        employeeId: employee.id!,
        at: at,
        photoPath: photoPath,
        standardHours: employee.standardHours,
      );
      if (!mounted) return;
      _showMessage('Check-out saved. Overtime: ${(overtime / 60).toStringAsFixed(2)} hours.');
      _reloadRecord();
    } catch (error) {
      _showMessage(error.toString().replaceFirst('Bad state: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _adjustAttendance(Employee employee, {required bool leave}) async {
    final result = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (context) => _ReasonDialog(isLeave: leave),
    );
    if (result == null || !mounted) return;
    try {
      if (leave) {
        await AppDatabase.instance.markLeave(
          employeeId: employee.id!,
          date: DateTime.now(),
          reason: result['reason'] as String,
          paid: result['paid'] as bool,
        );
        _showMessage('Leave entry saved.');
      } else {
        await AppDatabase.instance.markHalfDay(
          employeeId: employee.id!,
          date: DateTime.now(),
          reason: result['reason'] as String,
        );
        _showMessage('Half-day entry saved.');
      }
      if (mounted) _reloadRecord();
    } catch (error) {
      _showMessage(error.toString().replaceFirst('Bad state: ', ''));
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Employee>>(
        future: _employeesFuture,
        builder: (context, snapshot) {
          final employees = snapshot.data ?? [];
          if (_selectedEmployeeId == null && employees.isNotEmpty) {
            _selectedEmployeeId = employees.first.id;
            _recordFuture = AppDatabase.instance.getCurrentAttendance(_selectedEmployeeId!);
          }
          Employee? selected;
          for (final employee in employees) {
            if (employee.id == _selectedEmployeeId) selected = employee;
          }
          // Capture the selected employee in a final local so Dart can safely
          // promote it inside the nested FutureBuilder and button callbacks.
          final selectedEmployee = selected;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            children: [
              const Text('Attendance desk', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('Photo-verified punch-in and punch-out', style: TextStyle(color: Colors.white.withValues(alpha: 0.61), fontSize: 11.5)),
              const SizedBox(height: 18),
              GlassPanel(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('TODAY', style: TextStyle(color: champagne.withValues(alpha: 0.95), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.8)),
                    const SizedBox(height: 6),
                    Text(DateFormat('EEEE, dd MMMM yyyy').format(DateTime.now()), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 5),
                    Text('Current time: ${DateFormat('hh:mm:ss a').format(DateTime.now())}', style: TextStyle(color: Colors.white.withValues(alpha: 0.61), fontSize: 11)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator(color: aqua)))
              else if (employees.isEmpty)
                const EmptyState(icon: Icons.person_add_alt_1_rounded, title: 'Add employees first', description: 'Create staff profiles before you record their attendance.')
              else ...[
                Text('Select employee', style: TextStyle(color: Colors.white.withValues(alpha: 0.72), fontSize: 11, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: _selectedEmployeeId,
                  dropdownColor: deepTeal,
                  style: const TextStyle(color: Colors.white),
                  decoration: glassInput('Employee name', prefixIcon: const Icon(Icons.person_search_rounded, color: aqua)),
                  items: employees.map((employee) => DropdownMenuItem(value: employee.id, child: Text('${employee.name}  •  ${employee.role}'))).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedEmployeeId = value;
                      _recordFuture = value == null
                          ? null
                          : AppDatabase.instance.getCurrentAttendance(value);
                    });
                  },
                ),
                const SizedBox(height: 14),
                if (selectedEmployee != null)
                  FutureBuilder<AttendanceRecord?>(
                    future: _recordFuture,
                    builder: (context, recordSnapshot) {
                      final record = recordSnapshot.data;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          GlassPanel(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.badge_outlined, color: champagne, size: 20),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text(selectedEmployee.name, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800))),
                                    _StatusPill(status: record?.status, hasIn: record?.checkIn != null),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Text('${selectedEmployee.shiftName}  •  ${selectedEmployee.shiftStart} to ${selectedEmployee.shiftEnd}', style: TextStyle(color: Colors.white.withValues(alpha: 0.59), fontSize: 10.5)),
                                const SoftDivider(),
                                Row(
                                  children: [
                                    Expanded(child: _PunchInfo(label: 'CHECK-IN', value: readableTime(record?.checkIn), photoPath: record?.checkInPhoto)),
                                    const SizedBox(width: 12),
                                    Expanded(child: _PunchInfo(label: 'CHECK-OUT', value: readableTime(record?.checkOut), photoPath: record?.checkOutPhoto)),
                                  ],
                                ),
                                if (record?.reason.isNotEmpty == true) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(11),
                                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(12)),
                                    child: Text('Reason: ${record!.reason}${record.status == 'leave' ? (record.leavePaid ? ' • Paid leave' : ' • Unpaid leave') : ''}', style: TextStyle(color: Colors.white.withValues(alpha: 0.72), fontSize: 11)),
                                  ),
                                ],
                                if ((record?.overtimeMinutes ?? 0) > 0) ...[
                                  const SizedBox(height: 10),
                                  Text('Overtime recorded: ${((record!.overtimeMinutes) / 60).toStringAsFixed(2)} hours', style: const TextStyle(color: champagne, fontWeight: FontWeight.w700, fontSize: 11)),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 15),
                          Row(
                            children: [
                              Expanded(
                                child: PrimaryActionButton(
                                  label: _busy ? 'Please wait...' : 'Check in',
                                  icon: Icons.login_rounded,
                                  onPressed: _busy || record?.checkIn != null || record?.status == 'leave' ? null : () => _checkIn(selectedEmployee),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: PrimaryActionButton(
                                  label: 'Check out',
                                  icon: Icons.logout_rounded,
                                  secondary: true,
                                  onPressed: _busy || record?.checkIn == null || record?.checkOut != null ? null : () => _checkOut(selectedEmployee),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 11),
                          Row(
                            children: [
                              Expanded(child: OutlinedButton.icon(onPressed: _busy ? null : () => _adjustAttendance(selectedEmployee, leave: false), icon: const Icon(Icons.timelapse_rounded, size: 17), label: const Text('Half day'))),
                              const SizedBox(width: 10),
                              Expanded(child: OutlinedButton.icon(onPressed: _busy || record?.checkIn != null ? null : () => _adjustAttendance(selectedEmployee, leave: true), icon: const Icon(Icons.event_busy_rounded, size: 17), label: const Text('Leave'))),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text('A live camera photo is required for each punch. The app stores the photo, device date and time together on this phone.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: 0.43), fontSize: 10, height: 1.4)),
                        ],
                      );
                    },
                  ),
              ],
            ],
          );
        },
      );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({this.status, required this.hasIn});
  final String? status;
  final bool hasIn;

  @override
  Widget build(BuildContext context) {
    final label = switch (status) {
      'present' => hasIn ? 'PRESENT' : 'PENDING',
      'half_day' => 'HALF DAY',
      'leave' => 'ON LEAVE',
      _ => 'NOT MARKED',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(color: aqua.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(30), border: Border.all(color: aqua.withValues(alpha: 0.22))),
      child: Text(label, style: const TextStyle(color: aqua, fontSize: 8.5, fontWeight: FontWeight.w800, letterSpacing: 0.6)),
    );
  }
}

class _PunchInfo extends StatelessWidget {
  const _PunchInfo({required this.label, required this.value, this.photoPath});
  final String label;
  final String value;
  final String? photoPath;
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.48), fontSize: 8, letterSpacing: 1)),
          const SizedBox(height: 5),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
          const SizedBox(height: 7),
          if (photoPath != null && File(photoPath!).existsSync())
            ClipRRect(borderRadius: BorderRadius.circular(11), child: Image.file(File(photoPath!), width: 72, height: 62, fit: BoxFit.cover))
          else
            Container(
              width: 72,
              height: 62,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(11)),
              child: const Icon(Icons.photo_camera_back_outlined, color: Colors.white30, size: 22),
            ),
        ],
      );
}

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({required this.isLeave});
  final bool isLeave;

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final _reason = TextEditingController();
  bool _paid = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: deepTeal,
        title: Text(widget.isLeave ? 'Record leave' : 'Record half day', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _reason,
              maxLines: 3,
              style: const TextStyle(color: Colors.white),
              decoration: glassInput('Reason', hint: widget.isLeave ? 'Sick leave, personal work...' : 'Late arrival, early departure...'),
            ),
            if (widget.isLeave) ...[
              const SizedBox(height: 10),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Paid leave', style: TextStyle(color: Colors.white, fontSize: 13)),
                subtitle: const Text('Counts as one paid day in salary calculation', style: TextStyle(color: Colors.white54, fontSize: 10)),
                value: _paid,
                activeThumbColor: champagne,
                onChanged: (value) => setState(() => _paid = value),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (_reason.text.trim().isEmpty) return;
              Navigator.pop(context, {'reason': _reason.text.trim(), 'paid': _paid});
            },
            child: const Text('Save entry'),
          ),
        ],
      );
}
