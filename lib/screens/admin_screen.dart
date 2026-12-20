import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../data/app_database.dart';
import '../models/advance_entry.dart';
import '../models/app_user.dart';
import '../models/attendance.dart';
import '../services/auth_service.dart';
import '../services/auth_session.dart';
import '../services/formatters.dart';
import '../widgets.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  String _section = 'users';
  late Future<List<AppUser>> _usersFuture;
  late Future<List<Map<String, Object?>>> _attendanceFuture;
  late Future<List<Map<String, Object?>>> _advancesFuture;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _reloadAll();
  }

  void _reloadAll() {
    _usersFuture = AuthService.instance.getUsers();
    _attendanceFuture = AppDatabase.instance.getAdminAttendanceRows();
    _advancesFuture = AppDatabase.instance.getAdminAdvanceRows();
  }

  void _refresh() => setState(_reloadAll);

  Future<void> _createUser() async {
    final result = await showDialog<_NewUserData>(
      context: context,
      builder: (_) => const _CreateUserDialog(),
    );
    if (result == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await AuthService.instance.createUser(
        username: result.username,
        displayName: result.displayName,
        password: result.password,
      );
      _message('User account created. Share the username and temporary password securely.');
      _refresh();
    } catch (error) {
      _message('Could not create user: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleUser(AppUser user) async {
    final next = !user.isActive;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: deepTeal,
        title: Text(next ? 'Activate account?' : 'Deactivate account?', style: const TextStyle(color: Colors.white)),
        content: Text(next ? 'Allow ${user.displayName} to sign in again?' : 'This prevents ${user.displayName} from signing in. Existing records remain unchanged.', style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(next ? 'Activate' : 'Deactivate')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await AuthService.instance.setUserActive(userId: user.id, isActive: next);
      _message(next ? 'Account activated.' : 'Account deactivated.');
      _refresh();
    } catch (error) {
      _message('Could not update account: $error');
    }
  }

  Future<void> _resetPassword(AppUser user) async {
    final password = await showDialog<String>(context: context, builder: (_) => _ResetPasswordDialog(user: user));
    if (password == null || !mounted) return;
    try {
      await AuthService.instance.resetUserPassword(userId: user.id, newPassword: password);
      _message('Password reset for ${user.username}.');
    } catch (error) {
      _message('Could not reset password: $error');
    }
  }

  Future<void> _editAttendance(Map<String, Object?> row) async {
    final record = AttendanceRecord.fromMap(row);
    final updated = await showDialog<AttendanceRecord>(
      context: context,
      builder: (_) => _EditAttendanceDialog(record: record, employeeName: row['employee_name'] as String? ?? 'Employee'),
    );
    if (updated == null || !mounted) return;
    try {
      await AppDatabase.instance.updateAttendanceRecord(updated);
      _message('Attendance entry updated.');
      _refresh();
    } catch (error) {
      _message('Could not update attendance: $error');
    }
  }

  Future<void> _deleteAttendance(Map<String, Object?> row) async {
    final id = row['id'] as int;
    final name = row['employee_name'] as String? ?? 'employee';
    if (!await _confirmDelete('Delete attendance entry?', 'Delete the attendance record for $name on ${row['work_date']}? This cannot be undone.')) return;
    try {
      await AppDatabase.instance.deleteAttendanceRecord(id);
      _message('Attendance entry deleted.');
      _refresh();
    } catch (error) {
      _message('Could not delete attendance: $error');
    }
  }

  Future<void> _editAdvance(Map<String, Object?> row) async {
    final entry = AdvanceEntry.fromMap(row);
    final updated = await showDialog<AdvanceEntry>(
      context: context,
      builder: (_) => _EditAdvanceDialog(entry: entry, employeeName: row['employee_name'] as String? ?? 'Employee'),
    );
    if (updated == null || !mounted) return;
    try {
      await AppDatabase.instance.updateAdvance(updated);
      _message('Advance entry updated.');
      _refresh();
    } catch (error) {
      _message('Could not update advance: $error');
    }
  }

  Future<void> _deleteAdvance(Map<String, Object?> row) async {
    final id = row['id'] as int;
    final name = row['employee_name'] as String? ?? 'employee';
    if (!await _confirmDelete('Delete salary advance?', 'Delete the ${money((row['amount'] as num).toDouble())} advance for $name? This will change the payroll calculation.')) return;
    try {
      await AppDatabase.instance.deleteAdvance(id);
      _message('Advance entry deleted.');
      _refresh();
    } catch (error) {
      _message('Could not delete advance: $error');
    }
  }

  Future<bool> _confirmDelete(String title, String body) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: deepTeal,
          title: Text(title, style: const TextStyle(color: Colors.white)),
          content: Text(body, style: const TextStyle(color: Colors.white70)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
          ],
        ),
      ) ?? false;

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        children: [
          const Text('Administrator console', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Manage access and control changes to restaurant records', style: TextStyle(color: Colors.white.withValues(alpha: 0.61), fontSize: 11.5)),
          const SizedBox(height: 16),
          GlassPanel(
            padding: const EdgeInsets.all(13),
            radius: 16,
            child: Row(
              children: [
                const Icon(Icons.verified_user_rounded, color: champagne, size: 21),
                const SizedBox(width: 10),
                Expanded(child: Text('Signed in as ${AuthSession.instance.currentUser?.displayName ?? 'Administrator'}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11.5))),
                const Text('ADMIN', style: TextStyle(color: champagne, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _SectionChip(label: 'Users', icon: Icons.people_alt_outlined, selected: _section == 'users', onTap: () => setState(() => _section = 'users')),
              _SectionChip(label: 'Attendance', icon: Icons.fact_check_outlined, selected: _section == 'attendance', onTap: () => setState(() => _section = 'attendance')),
              _SectionChip(label: 'Advances', icon: Icons.payments_outlined, selected: _section == 'advances', onTap: () => setState(() => _section = 'advances')),
            ],
          ),
          const SizedBox(height: 14),
          if (_section == 'users') _usersSection(),
          if (_section == 'attendance') _attendanceSection(),
          if (_section == 'advances') _advancesSection(),
          const SizedBox(height: 12),
          Text('Record changes are restricted to administrator accounts. New operational entries can be submitted by signed-in users; existing entries cannot be overwritten by regular users.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: 0.42), fontSize: 10, height: 1.45)),
        ],
      );

  Widget _usersSection() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(
            'App user accounts',
            trailing: TextButton.icon(
              onPressed: _busy ? null : _createUser,
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
              label: const Text('Create user'),
            ),
          ),
          const SizedBox(height: 10),
          FutureBuilder<List<AppUser>>(
            future: _usersFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator(color: aqua)));
              if (snapshot.hasError) return _ErrorPanel(message: 'Could not load users: ${snapshot.error}');
              final users = snapshot.data ?? [];
              return Column(
                children: users.map((user) => Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: GlassPanel(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
                    radius: 16,
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: (user.isAdmin ? champagne : aqua).withValues(alpha: 0.16),
                          child: Icon(user.isAdmin ? Icons.admin_panel_settings_rounded : Icons.person_outline_rounded, color: user.isAdmin ? champagne : aqua, size: 20),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(user.displayName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5)),
                              const SizedBox(height: 3),
                              Text('@${user.username}  •  ${user.role.toUpperCase()}', style: TextStyle(color: Colors.white.withValues(alpha: 0.55), fontSize: 9.5)),
                              const SizedBox(height: 4),
                              Text(user.isActive ? 'Active account' : 'Deactivated', style: TextStyle(color: user.isActive ? aqua : Colors.orangeAccent, fontSize: 9, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                        if (!user.isAdmin) PopupMenuButton<String>(
                          color: deepTeal,
                          icon: const Icon(Icons.more_vert_rounded, color: Colors.white70),
                          onSelected: (action) {
                            if (action == 'reset') _resetPassword(user);
                            if (action == 'toggle') _toggleUser(user);
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(value: 'reset', child: Text('Reset password', style: TextStyle(color: Colors.white))),
                            PopupMenuItem(value: 'toggle', child: Text(user.isActive ? 'Deactivate user' : 'Activate user', style: const TextStyle(color: Colors.white))),
                          ],
                        ),
                      ],
                    ),
                  ),
                )).toList(),
              );
            },
          ),
          const SizedBox(height: 4),
          const _InfoPanel(text: 'Regular accounts can record new attendance and salary advances, view payroll and export reports. They cannot edit or delete existing records, employee profiles or user accounts.'),
        ],
      );

  Widget _attendanceSection() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Attendance records'),
          const SizedBox(height: 6),
          Text('Latest 150 entries • edits and deletions recalculate payroll and reports', style: TextStyle(color: Colors.white.withValues(alpha: 0.55), fontSize: 10)),
          const SizedBox(height: 10),
          FutureBuilder<List<Map<String, Object?>>>(
            future: _attendanceFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator(color: aqua)));
              if (snapshot.hasError) return _ErrorPanel(message: 'Could not load attendance: ${snapshot.error}');
              final rows = snapshot.data ?? [];
              if (rows.isEmpty) return const EmptyState(icon: Icons.fact_check_outlined, title: 'No attendance records yet', description: 'Attendance entries will appear here after the first check-in, leave or half-day record.');
              return Column(children: rows.map((row) => _RecordCard(
                title: row['employee_name'] as String? ?? 'Employee',
                subtitle: '${row['work_date']}  •  ${(row['status'] as String).replaceAll('_', ' ').toUpperCase()}',
                detail: _attendanceDetail(row),
                onEdit: () => _editAttendance(row),
                onDelete: () => _deleteAttendance(row),
              )).toList());
            },
          ),
        ],
      );

  String _attendanceDetail(Map<String, Object?> row) {
    final checkIn = row['check_in'] as String?;
    final checkOut = row['check_out'] as String?;
    final reason = row['reason'] as String? ?? '';
    final ot = row['overtime_minutes'] as int? ?? 0;
    final parts = <String>[];
    if (checkIn != null) parts.add('In ${DateFormat('hh:mm a').format(DateTime.parse(checkIn))}');
    if (checkOut != null) parts.add('Out ${DateFormat('hh:mm a').format(DateTime.parse(checkOut))}');
    if (ot > 0) parts.add('OT ${(ot / 60).toStringAsFixed(1)}h');
    if (reason.isNotEmpty) parts.add(reason);
    final creator = row['created_by_username'] as String?;
    if (creator != null) parts.add('Entered by $creator');
    final editor = row['updated_by_username'] as String?;
    if (editor != null && editor != creator) parts.add('Last changed by $editor');
    return parts.isEmpty ? 'No additional details' : parts.join('  •  ');
  }

  Widget _advancesSection() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Salary advance records'),
          const SizedBox(height: 6),
          Text('Latest 150 entries • changes immediately affect net salary', style: TextStyle(color: Colors.white.withValues(alpha: 0.55), fontSize: 10)),
          const SizedBox(height: 10),
          FutureBuilder<List<Map<String, Object?>>>(
            future: _advancesFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator(color: aqua)));
              if (snapshot.hasError) return _ErrorPanel(message: 'Could not load advances: ${snapshot.error}');
              final rows = snapshot.data ?? [];
              if (rows.isEmpty) return const EmptyState(icon: Icons.payments_outlined, title: 'No advances yet', description: 'New salary advance entries will appear here.');
              return Column(children: rows.map((row) => _RecordCard(
                title: row['employee_name'] as String? ?? 'Employee',
                subtitle: '${row['advance_date']}  •  ${money((row['amount'] as num).toDouble())}',
                detail: '${row['reason'] ?? 'No reason entered'}${row['created_by_username'] == null ? '' : '  •  Entered by ${row['created_by_username']}'}${row['updated_by_username'] == null ? '' : '  •  Updated by ${row['updated_by_username']}'}',
                onEdit: () => _editAdvance(row),
                onDelete: () => _deleteAdvance(row),
              )).toList());
            },
          ),
        ],
      );
}

class _SectionChip extends StatelessWidget {
  const _SectionChip({required this.label, required this.icon, required this.selected, required this.onTap});
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ChoiceChip(
        selected: selected,
        onSelected: (_) => onTap(),
        avatar: Icon(icon, size: 16, color: selected ? champagne : Colors.white70),
        label: Text(label),
        selectedColor: champagne.withValues(alpha: 0.17),
        backgroundColor: Colors.white.withValues(alpha: 0.055),
        side: BorderSide(color: selected ? champagne.withValues(alpha: 0.48) : Colors.white.withValues(alpha: 0.12)),
        labelStyle: TextStyle(color: selected ? champagne : Colors.white70, fontWeight: FontWeight.w700, fontSize: 11),
      );
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({required this.title, required this.subtitle, required this.detail, required this.onEdit, required this.onDelete});
  final String title;
  final String subtitle;
  final String detail;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: GlassPanel(
          padding: const EdgeInsets.all(13),
          radius: 16,
          child: Row(
            children: [
              const Icon(Icons.receipt_long_outlined, color: aqua, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                    const SizedBox(height: 3),
                    Text(subtitle, style: const TextStyle(color: champagne, fontSize: 10, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(detail, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withValues(alpha: 0.55), fontSize: 9, height: 1.4)),
                  ],
                ),
              ),
              IconButton(tooltip: 'Edit record', onPressed: onEdit, icon: const Icon(Icons.edit_outlined, color: aqua, size: 19)),
              IconButton(tooltip: 'Delete record', onPressed: onDelete, icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 19)),
            ],
          ),
        ),
      );
}

class _CreateUserDialog extends StatefulWidget {
  const _CreateUserDialog();
  @override
  State<_CreateUserDialog> createState() => _CreateUserDialogState();
}

class _CreateUserDialogState extends State<_CreateUserDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: deepTeal,
        title: const Text('Create app user', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
        content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('New accounts receive the regular User role. Only the restaurant administrator can modify or delete records.', style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 10.5, height: 1.4)),
                const SizedBox(height: 13),
                TextFormField(controller: _name, validator: (v) => v == null || v.trim().isEmpty ? 'Enter the user name' : null, style: const TextStyle(color: Colors.white), decoration: glassInput('Full name')),
                const SizedBox(height: 10),
                TextFormField(controller: _username, validator: (v) {
                  final value = v?.trim() ?? '';
                  return value.length < 3 || value.length > 32 || !RegExp(r'^[a-zA-Z0-9._-]+$').hasMatch(value) ? 'Use 3–32 valid username characters' : null;
                }, style: const TextStyle(color: Colors.white), decoration: glassInput('Username')),
                const SizedBox(height: 10),
                TextFormField(controller: _password, obscureText: true, validator: (v) => (v ?? '').length < 8 ? 'Minimum 8 characters' : null, style: const TextStyle(color: Colors.white), decoration: glassInput('Temporary password')),
                const SizedBox(height: 10),
                TextFormField(controller: _confirm, obscureText: true, validator: (v) => v != _password.text ? 'Passwords do not match' : null, style: const TextStyle(color: Colors.white), decoration: glassInput('Confirm password')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(context, _NewUserData(_name.text.trim(), _username.text.trim(), _password.text));
          }, child: const Text('Create user')),
        ],
      );
}

class _NewUserData {
  const _NewUserData(this.displayName, this.username, this.password);
  final String displayName;
  final String username;
  final String password;
}

class _ResetPasswordDialog extends StatefulWidget {
  const _ResetPasswordDialog({required this.user});
  final AppUser user;
  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: deepTeal,
        title: Text('Reset ${widget.user.username}', style: const TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _password, obscureText: true, style: const TextStyle(color: Colors.white), decoration: glassInput('New password (8+ characters)')),
            const SizedBox(height: 10),
            TextField(controller: _confirm, obscureText: true, style: const TextStyle(color: Colors.white), decoration: glassInput('Confirm new password')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            if (_password.text.length < 8) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password must contain at least 8 characters.')));
              return;
            }
            if (_password.text != _confirm.text) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Passwords do not match.')));
              return;
            }
            Navigator.pop(context, _password.text);
          }, child: const Text('Reset password')),
        ],
      );
}

class _EditAttendanceDialog extends StatefulWidget {
  const _EditAttendanceDialog({required this.record, required this.employeeName});
  final AttendanceRecord record;
  final String employeeName;
  @override
  State<_EditAttendanceDialog> createState() => _EditAttendanceDialogState();
}

class _EditAttendanceDialogState extends State<_EditAttendanceDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _date;
  late final TextEditingController _reason;
  late final TextEditingController _overtime;
  late final TextEditingController _checkIn;
  late final TextEditingController _checkOut;
  late String _status;
  late bool _paid;

  @override
  void initState() {
    super.initState();
    _date = TextEditingController(text: widget.record.workDate);
    _reason = TextEditingController(text: widget.record.reason);
    _overtime = TextEditingController(text: widget.record.overtimeMinutes.toString());
    _checkIn = TextEditingController(text: _timeValue(widget.record.checkIn));
    _checkOut = TextEditingController(text: _timeValue(widget.record.checkOut));
    _status = widget.record.status;
    _paid = widget.record.leavePaid;
  }

  String _timeValue(String? value) {
    if (value == null) return '';
    final parsed = DateTime.tryParse(value);
    return parsed == null ? '' : DateFormat('HH:mm').format(parsed);
  }

  DateTime? _combineDateAndTime(String date, String time) {
    if (time.trim().isEmpty) return null;
    final dateValue = DateTime.parse(date);
    final match = RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$').firstMatch(time.trim());
    if (match == null) throw const FormatException('Use 24-hour time, for example 18:30.');
    final parts = time.trim().split(':');
    return DateTime(dateValue.year, dateValue.month, dateValue.day, int.parse(parts[0]), int.parse(parts[1]));
  }

  @override
  void dispose() {
    _date.dispose();
    _reason.dispose();
    _overtime.dispose();
    _checkIn.dispose();
    _checkOut.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: deepTeal,
        title: Text('Edit attendance • ${widget.employeeName}', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
        content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(controller: _date, validator: (v) => DateTime.tryParse(v ?? '') == null ? 'Use YYYY-MM-DD' : null, style: const TextStyle(color: Colors.white), decoration: glassInput('Work date (YYYY-MM-DD)')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  dropdownColor: deepTeal,
                  style: const TextStyle(color: Colors.white),
                  decoration: glassInput('Attendance status'),
                  items: const [
                    DropdownMenuItem(value: 'present', child: Text('Present')),
                    DropdownMenuItem(value: 'half_day', child: Text('Half day')),
                    DropdownMenuItem(value: 'leave', child: Text('Leave')),
                  ],
                  onChanged: (value) => setState(() => _status = value ?? 'present'),
                ),
                const SizedBox(height: 10),
                TextFormField(controller: _checkIn, validator: (v) => (v ?? '').isNotEmpty && !RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$').hasMatch(v!.trim()) ? 'Use HH:MM (24-hour)' : null, style: const TextStyle(color: Colors.white), decoration: glassInput('Check-in time (HH:MM, optional)')),
                const SizedBox(height: 10),
                TextFormField(controller: _checkOut, validator: (v) => (v ?? '').isNotEmpty && !RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$').hasMatch(v!.trim()) ? 'Use HH:MM (24-hour)' : null, style: const TextStyle(color: Colors.white), decoration: glassInput('Check-out time (HH:MM, optional)')),
                const SizedBox(height: 10),
                TextFormField(controller: _reason, validator: (v) => _status != 'present' && (v == null || v.trim().isEmpty) ? 'A reason is required for leave or half day' : null, style: const TextStyle(color: Colors.white), maxLines: 2, decoration: glassInput('Reason / admin note')),
                const SizedBox(height: 10),
                TextFormField(controller: _overtime, keyboardType: TextInputType.number, validator: (v) => int.tryParse(v ?? '') == null || int.parse(v!) < 0 ? 'Enter overtime minutes' : null, style: const TextStyle(color: Colors.white), decoration: glassInput('Overtime minutes')),
                if (_status == 'leave') CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _paid,
                  onChanged: (value) => setState(() => _paid = value ?? false),
                  title: const Text('Paid leave', style: TextStyle(color: Colors.white, fontSize: 12)),
                  activeColor: champagne,
                  checkColor: ink,
                ),
                const SizedBox(height: 4),
                Text('Punch photos stay attached to this record. Times use 24-hour HH:MM format; an overnight check-out earlier than check-in is saved on the following date.', style: TextStyle(color: Colors.white.withValues(alpha: 0.54), fontSize: 9.5, height: 1.35)),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            final status = _status;
            final date = _date.text.trim();
            DateTime? checkIn = status == 'leave' ? null : _combineDateAndTime(date, _checkIn.text);
            DateTime? checkOut = status == 'leave' ? null : _combineDateAndTime(date, _checkOut.text);
            if (checkOut != null && checkIn != null && !checkOut.isAfter(checkIn)) {
              checkOut = checkOut.add(const Duration(days: 1));
            }
            Navigator.pop(context, AttendanceRecord(
              id: widget.record.id,
              employeeId: widget.record.employeeId,
              workDate: date,
              status: status,
              checkIn: checkIn?.toIso8601String(),
              checkInPhoto: status == 'leave' ? null : widget.record.checkInPhoto,
              checkOut: checkOut?.toIso8601String(),
              checkOutPhoto: status == 'leave' ? null : widget.record.checkOutPhoto,
              reason: _reason.text.trim(),
              leavePaid: status == 'leave' && _paid,
              overtimeMinutes: status == 'leave' ? 0 : int.parse(_overtime.text.trim()),
            ));
          }, child: const Text('Save changes')),
        ],
      );
}

class _EditAdvanceDialog extends StatefulWidget {
  const _EditAdvanceDialog({required this.entry, required this.employeeName});
  final AdvanceEntry entry;
  final String employeeName;
  @override
  State<_EditAdvanceDialog> createState() => _EditAdvanceDialogState();
}

class _EditAdvanceDialogState extends State<_EditAdvanceDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount;
  late final TextEditingController _date;
  late final TextEditingController _reason;

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController(text: widget.entry.amount.toStringAsFixed(2));
    _date = TextEditingController(text: widget.entry.date);
    _reason = TextEditingController(text: widget.entry.reason);
  }

  @override
  void dispose() {
    _amount.dispose();
    _date.dispose();
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: deepTeal,
        title: Text('Edit advance • ${widget.employeeName}', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
        content: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(controller: _amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), validator: (v) { final amount = double.tryParse(v ?? ''); return amount == null || amount <= 0 ? 'Enter a valid amount' : null; }, style: const TextStyle(color: Colors.white), decoration: glassInput('Amount (Rs.)')),
              const SizedBox(height: 10),
              TextFormField(controller: _date, validator: (v) => DateTime.tryParse(v ?? '') == null ? 'Use YYYY-MM-DD' : null, style: const TextStyle(color: Colors.white), decoration: glassInput('Advance date (YYYY-MM-DD)')),
              const SizedBox(height: 10),
              TextFormField(controller: _reason, style: const TextStyle(color: Colors.white), maxLines: 2, decoration: glassInput('Reason')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(context, AdvanceEntry(
              id: widget.entry.id,
              employeeId: widget.entry.employeeId,
              amount: double.parse(_amount.text.trim()),
              date: _date.text.trim(),
              reason: _reason.text.trim(),
            ));
          }, child: const Text('Save changes')),
        ],
      );
}

class _InfoPanel extends StatelessWidget {
  const _InfoPanel({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => GlassPanel(
        padding: const EdgeInsets.all(13),
        radius: 15,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.shield_outlined, color: champagne, size: 18),
            const SizedBox(width: 9),
            Expanded(child: Text(text, style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 10, height: 1.45))),
          ],
        ),
      );
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => GlassPanel(child: Text(message, style: const TextStyle(color: Colors.orangeAccent, fontSize: 11)));
}
