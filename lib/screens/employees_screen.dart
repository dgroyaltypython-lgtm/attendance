import 'package:material_ui/material_ui.dart';

import '../data/app_database.dart';
import '../models/employee.dart';
import '../services/formatters.dart';
import '../services/auth_session.dart';
import '../widgets.dart';

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  late Future<List<Employee>> _employeesFuture;

  @override
  void initState() {
    super.initState();
    _employeesFuture = AppDatabase.instance.getEmployees();
  }

  void _reload() => setState(() => _employeesFuture = AppDatabase.instance.getEmployees());

  Future<void> _openForm([Employee? employee]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => EmployeeFormPage(employee: employee)),
    );
    if (saved == true && mounted) _reload();
  }

  Future<void> _archive(Employee employee) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: deepTeal,
        title: const Text('Archive employee?', style: TextStyle(color: Colors.white)),
        content: Text('${employee.name} will be hidden from active lists. Existing attendance and payroll history will be kept.', style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Archive')),
        ],
      ),
    );
    if (confirmed == true && employee.id != null && mounted) {
      await AppDatabase.instance.deactivateEmployee(employee.id!);
      if (mounted) _reload();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Employee>>(
        future: _employeesFuture,
        builder: (context, snapshot) {
          final employees = snapshot.data ?? [];
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Restaurant team', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800)),
                        SizedBox(height: 4),
                        Text('Employee profiles, shifts and salary settings', style: TextStyle(color: Colors.white60, fontSize: 11.5)),
                      ],
                    ),
                  ),
                  if (AuthSession.instance.isAdmin)
                    PrimaryActionButton(label: 'Add', icon: Icons.add_rounded, compact: true, onPressed: () => _openForm()),
                ],
              ),
              const SizedBox(height: 20),
              GlassPanel(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                radius: 17,
                child: Row(
                  children: [
                    const Icon(Icons.groups_2_rounded, color: champagne, size: 21),
                    const SizedBox(width: 11),
                    Expanded(child: Text('${employees.length} active ${employees.length == 1 ? 'employee' : 'employees'}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
                    Text('STAFF REGISTER', style: TextStyle(color: Colors.white.withValues(alpha: 0.45), fontSize: 9, letterSpacing: 1.5)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator(color: aqua)))
              else if (employees.isEmpty)
                const EmptyState(icon: Icons.person_add_alt_1_rounded, title: 'Build your staff register', description: 'Add each employee with their role, shift timing, salary basis and overtime rate. These details are used in attendance and payroll.')
              else
                ...employees.map((employee) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _EmployeeCard(
                        employee: employee,
                        onEdit: () => _openForm(employee),
                        onArchive: () => _archive(employee),
                        canManage: AuthSession.instance.isAdmin,
                      ),
                    )),
              const SizedBox(height: 8),
              Text('Employee records remain on this phone. Archived staff keep their historical records.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: 0.40), fontSize: 10, height: 1.4)),
            ],
          );
        },
      );
}

class _EmployeeCard extends StatelessWidget {
  const _EmployeeCard({required this.employee, required this.onEdit, required this.onArchive, required this.canManage});
  final Employee employee;
  final VoidCallback onEdit;
  final VoidCallback onArchive;
  final bool canManage;

  @override
  Widget build(BuildContext context) => GlassPanel(
        padding: const EdgeInsets.all(15),
        radius: 19,
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    gradient: const LinearGradient(colors: [Color(0xFF277F7E), Color(0xFF164B55)]),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    employee.name.trim().split(RegExp(r'\s+')).take(2).map((e) => e.isEmpty ? '' : e[0].toUpperCase()).join(),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(employee.name, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(employee.role, style: TextStyle(color: aqua.withValues(alpha: 0.95), fontSize: 11, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                if (canManage)
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_horiz_rounded, color: Colors.white70),
                    color: deepTeal,
                    onSelected: (value) => value == 'edit' ? onEdit() : onArchive(),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit profile', style: TextStyle(color: Colors.white))),
                      PopupMenuItem(value: 'archive', child: Text('Archive employee', style: TextStyle(color: Colors.white))),
                    ],
                  ),
              ],
            ),
            const SoftDivider(),
            Row(
              children: [
                Expanded(child: _Info(label: 'SHIFT', value: employee.shiftName)),
                Expanded(child: _Info(label: 'TIMING', value: '${employee.shiftStart} – ${employee.shiftEnd}')),
              ],
            ),
            const SizedBox(height: 13),
            Row(
              children: [
                Expanded(child: _Info(label: employee.salaryType == 'monthly' ? 'MONTHLY SALARY' : 'DAILY WAGE', value: money(employee.baseSalary))),
                Expanded(child: _Info(label: 'OT / HOUR', value: money(employee.overtimeRate))),
              ],
            ),
          ],
        ),
      );
}

class _Info extends StatelessWidget {
  const _Info({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.43), fontSize: 8.5, letterSpacing: 1)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600)),
        ],
      );
}

class EmployeeFormPage extends StatefulWidget {
  const EmployeeFormPage({super.key, this.employee});
  final Employee? employee;

  @override
  State<EmployeeFormPage> createState() => _EmployeeFormPageState();
}

class _EmployeeFormPageState extends State<EmployeeFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _role;
  late final TextEditingController _phone;
  late final TextEditingController _shiftName;
  late final TextEditingController _shiftStart;
  late final TextEditingController _shiftEnd;
  late final TextEditingController _salary;
  late final TextEditingController _otRate;
  late final TextEditingController _hours;
  String _salaryType = 'monthly';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final employee = widget.employee;
    _name = TextEditingController(text: employee?.name ?? '');
    _role = TextEditingController(text: employee?.role ?? '');
    _phone = TextEditingController(text: employee?.phone ?? '');
    _shiftName = TextEditingController(text: employee?.shiftName ?? 'General');
    _shiftStart = TextEditingController(text: employee?.shiftStart ?? '10:00');
    _shiftEnd = TextEditingController(text: employee?.shiftEnd ?? '18:00');
    _salary = TextEditingController(text: employee?.baseSalary.toString() ?? '15000');
    _otRate = TextEditingController(text: employee?.overtimeRate.toString() ?? '75');
    _hours = TextEditingController(text: employee?.standardHours.toString() ?? '8');
    _salaryType = employee?.salaryType ?? 'monthly';
  }

  @override
  void dispose() {
    for (final controller in [_name, _role, _phone, _shiftName, _shiftStart, _shiftEnd, _salary, _otRate, _hours]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _required(String? value) => value == null || value.trim().isEmpty ? 'This field is required' : null;
  String? _nonNegativeNumber(String? value) {
    final number = double.tryParse(value ?? '');
    if (number == null || number < 0) return 'Enter a valid amount';
    return null;
  }
  String? _greaterThanZero(String? value) {
    final number = double.tryParse(value ?? '');
    if (number == null || number <= 0) return 'Enter a value greater than zero';
    return null;
  }
  String? _time(String? value) {
    final match = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(value ?? '');
    return match ? null : 'Use 24-hour time, e.g. 09:30';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final employee = Employee(
        id: widget.employee?.id,
        name: _name.text.trim(),
        role: _role.text.trim(),
        phone: _phone.text.trim(),
        shiftName: _shiftName.text.trim(),
        shiftStart: _shiftStart.text.trim(),
        shiftEnd: _shiftEnd.text.trim(),
        salaryType: _salaryType,
        baseSalary: double.parse(_salary.text.trim()),
        overtimeRate: double.parse(_otRate.text.trim()),
        standardHours: double.parse(_hours.text.trim()),
      );
      await AppDatabase.instance.saveEmployee(employee);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save employee: $error')));
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: ink,
        appBar: AppBar(
          backgroundColor: deepTeal,
          foregroundColor: Colors.white,
          title: Text(widget.employee == null ? 'Add employee' : 'Edit employee'),
        ),
        body: ScreenBackground(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text('Employee information', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                GlassPanel(
                  child: Column(
                    children: [
                      TextFormField(controller: _name, validator: _required, style: const TextStyle(color: Colors.white), textCapitalization: TextCapitalization.words, decoration: glassInput('Full name', prefixIcon: const Icon(Icons.person_outline, color: aqua))),
                      const SizedBox(height: 12),
                      TextFormField(controller: _role, validator: _required, style: const TextStyle(color: Colors.white), textCapitalization: TextCapitalization.words, decoration: glassInput('Designation / role', hint: 'Chef, waiter, cashier...', prefixIcon: const Icon(Icons.badge_outlined, color: aqua))),
                      const SizedBox(height: 12),
                      TextFormField(controller: _phone, keyboardType: TextInputType.phone, style: const TextStyle(color: Colors.white), decoration: glassInput('Mobile number (optional)', prefixIcon: const Icon(Icons.phone_outlined, color: aqua))),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Shift configuration', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                GlassPanel(
                  child: Column(
                    children: [
                      TextFormField(controller: _shiftName, validator: _required, style: const TextStyle(color: Colors.white), decoration: glassInput('Shift name', hint: 'Morning / General / Evening', prefixIcon: const Icon(Icons.schedule_rounded, color: aqua))),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: TextFormField(controller: _shiftStart, validator: _time, style: const TextStyle(color: Colors.white), decoration: glassInput('Shift starts', hint: '09:00'))),
                          const SizedBox(width: 10),
                          Expanded(child: TextFormField(controller: _shiftEnd, validator: _time, style: const TextStyle(color: Colors.white), decoration: glassInput('Shift ends', hint: '17:00'))),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(controller: _hours, validator: _greaterThanZero, keyboardType: const TextInputType.numberWithOptions(decimal: true), style: const TextStyle(color: Colors.white), decoration: glassInput('Standard paid shift hours', hint: '8')),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Salary configuration', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                GlassPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _salaryType,
                        dropdownColor: deepTeal,
                        style: const TextStyle(color: Colors.white),
                        decoration: glassInput('Salary basis'),
                        items: const [
                          DropdownMenuItem(value: 'monthly', child: Text('Fixed monthly salary')),
                          DropdownMenuItem(value: 'daily', child: Text('Daily wage')),
                        ],
                        onChanged: (value) => setState(() => _salaryType = value ?? 'monthly'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(controller: _salary, validator: _greaterThanZero, keyboardType: const TextInputType.numberWithOptions(decimal: true), style: const TextStyle(color: Colors.white), decoration: glassInput(_salaryType == 'monthly' ? 'Monthly salary (Rs.)' : 'Daily wage (Rs.)', prefixIcon: const Icon(Icons.currency_rupee_rounded, color: aqua))),
                      const SizedBox(height: 12),
                      TextFormField(controller: _otRate, validator: _nonNegativeNumber, keyboardType: const TextInputType.numberWithOptions(decimal: true), style: const TextStyle(color: Colors.white), decoration: glassInput('Overtime rate per hour (Rs.)', prefixIcon: const Icon(Icons.more_time_rounded, color: aqua))),
                      const SizedBox(height: 10),
                      Text('Monthly salary is prorated by paid days in the selected month. Daily wage is multiplied by paid days. Overtime is added and advances are deducted.', style: TextStyle(color: Colors.white.withValues(alpha: 0.60), fontSize: 10.5, height: 1.45)),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                PrimaryActionButton(label: _saving ? 'Saving...' : 'Save employee profile', icon: Icons.check_circle_outline_rounded, onPressed: _saving ? null : _save),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      );
}
