import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../data/app_database.dart';
import '../models/employee.dart';
import '../services/auth_session.dart';
import '../widgets.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.onNavigate});
  final ValueChanged<int> onNavigate;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<Map<String, Object>> _dashboardFuture;

  @override
  void initState() {
    super.initState();
    _dashboardFuture = _loadDashboard();
  }

  Future<Map<String, Object>> _loadDashboard() async {
    final counts = await AppDatabase.instance.getDashboardCounts(DateTime.now());
    final employees = await AppDatabase.instance.getEmployees();
    return {'counts': counts, 'employees': employees};
  }

  void _refresh() => setState(() => _dashboardFuture = _loadDashboard());

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        color: deepTeal,
        backgroundColor: champagne,
        onRefresh: () async => _refresh(),
        child: FutureBuilder<Map<String, Object>>(
          future: _dashboardFuture,
          builder: (context, snapshot) {
            final counts = snapshot.data?['counts'] as Map<String, int>? ?? {};
            final employees = snapshot.data?['employees'] as List<Employee>? ?? [];
            final today = DateTime.now();
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(colors: [champagne, Color(0xFFB78C52)]),
                        boxShadow: [BoxShadow(color: champagne.withValues(alpha: 0.24), blurRadius: 20)],
                      ),
                      child: const Icon(Icons.waves_rounded, color: ink, size: 26),
                    ),
                    const SizedBox(width: 13),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('COASTAL PEARL', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
                          SizedBox(height: 3),
                          Text('STAFF & PAYROLL', style: TextStyle(color: aqua, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 2.2)),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _refresh,
                      icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
                      tooltip: 'Refresh dashboard',
                    ),
                  ],
                ),
                const SizedBox(height: 23),
                GlassPanel(
                  padding: const EdgeInsets.all(19),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(DateFormat('EEEE, dd MMMM yyyy').format(today), style: TextStyle(color: Colors.white.withValues(alpha: 0.66), fontSize: 12)),
                      const SizedBox(height: 8),
                      Text('Good day, ${AuthSession.instance.currentUser?.displayName ?? 'Team'}.', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text('Your restaurant team, attendance and payroll at a glance.', style: TextStyle(color: Colors.white.withValues(alpha: 0.67), fontSize: 12, height: 1.4)),
                      const SizedBox(height: 17),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined, color: champagne, size: 15),
                          const SizedBox(width: 5),
                          Text('Aare Ware  •  Ratnagiri, Maharashtra', style: TextStyle(color: Colors.white.withValues(alpha: 0.77), fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const SectionTitle('Today at a glance'),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 11,
                  crossAxisSpacing: 11,
                  childAspectRatio: 1.32,
                  children: [
                    MetricCard(label: 'Active employees', value: '${counts['employees'] ?? 0}', icon: Icons.groups_2_rounded, note: 'STAFF'),
                    MetricCard(label: 'Checked in today', value: '${counts['present'] ?? 0}', icon: Icons.login_rounded, note: 'TODAY'),
                    MetricCard(label: 'Checked out', value: '${counts['checkedOut'] ?? 0}', icon: Icons.task_alt_rounded, note: 'CLOSED'),
                    MetricCard(label: 'Current month', value: DateFormat('MMM').format(today), icon: Icons.calendar_month_rounded, note: '${today.year}'),
                  ],
                ),
                const SizedBox(height: 23),
                const SectionTitle('Quick actions'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _QuickAction(
                        icon: Icons.how_to_reg_rounded,
                        title: 'Mark attendance',
                        subtitle: 'Photo check-in / out',
                        onTap: () => widget.onNavigate(2),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: _QuickAction(
                        icon: Icons.person_add_alt_1_rounded,
                        title: AuthSession.instance.isAdmin ? 'Add employee' : 'View staff',
                        subtitle: AuthSession.instance.isAdmin ? 'Create staff profile' : 'Staff directory',
                        onTap: () => widget.onNavigate(1),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 23),
                SectionTitle('Team overview', trailing: TextButton(onPressed: () => widget.onNavigate(1), child: const Text('View all'))),
                const SizedBox(height: 10),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const Center(child: Padding(padding: EdgeInsets.all(22), child: CircularProgressIndicator(color: aqua)))
                else if (employees.isEmpty)
                  const EmptyState(icon: Icons.person_add_alt_1_rounded, title: 'No employees added yet', description: 'Add your restaurant team to begin recording attendance and calculating salaries.')
                else
                  ...employees.take(4).map((employee) => Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: GlassPanel(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          radius: 17,
                          child: Row(
                            children: [
                              _InitialAvatar(name: employee.name),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(employee.name, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 3),
                                    Text('${employee.role}  •  ${employee.shiftName}', style: TextStyle(color: Colors.white.withValues(alpha: 0.58), fontSize: 10.5)),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded, color: Colors.white38),
                            ],
                          ),
                        ),
                      )),
                const SizedBox(height: 8),
                Text('Offline-first • Data is stored on this phone', textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: 0.38), fontSize: 10)),
              ],
            );
          },
        ),
      );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: GlassPanel(
          padding: const EdgeInsets.all(14),
          radius: 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: champagne, size: 23),
              const SizedBox(height: 13),
              Text(title, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(subtitle, style: TextStyle(color: Colors.white.withValues(alpha: 0.56), fontSize: 10)),
            ],
          ),
        ),
      );
}

class _InitialAvatar extends StatelessWidget {
  const _InitialAvatar({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final initials = name.trim().split(RegExp(r'\s+')).take(2).map((e) => e.isEmpty ? '' : e[0].toUpperCase()).join();
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: aqua.withValues(alpha: 0.13),
        border: Border.all(color: aqua.withValues(alpha: 0.22)),
      ),
      child: Text(initials, style: const TextStyle(color: aqua, fontSize: 12, fontWeight: FontWeight.w800)),
    );
  }
}
