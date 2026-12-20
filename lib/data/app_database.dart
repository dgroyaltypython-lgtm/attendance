import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/advance_entry.dart';
import '../models/app_user.dart';
import '../models/attendance.dart';
import '../models/employee.dart';
import '../services/auth_session.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final root = await getDatabasesPath();
    final dbPath = p.join(root, 'coastal_pearl_staff_v1.db');
    _database = await openDatabase(
      dbPath,
      version: 2,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await _createUsersTable(db);
        await db.execute('''
          CREATE TABLE employees (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            role TEXT NOT NULL,
            phone TEXT NOT NULL DEFAULT '',
            shift_name TEXT NOT NULL,
            shift_start TEXT NOT NULL,
            shift_end TEXT NOT NULL,
            salary_type TEXT NOT NULL CHECK (salary_type IN ('monthly', 'daily')),
            base_salary REAL NOT NULL,
            overtime_rate REAL NOT NULL DEFAULT 0,
            standard_hours REAL NOT NULL DEFAULT 8,
            is_active INTEGER NOT NULL DEFAULT 1,
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE attendance (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            employee_id INTEGER NOT NULL,
            work_date TEXT NOT NULL,
            status TEXT NOT NULL CHECK (status IN ('present', 'half_day', 'leave')),
            check_in TEXT,
            check_in_photo TEXT,
            check_out TEXT,
            check_out_photo TEXT,
            reason TEXT NOT NULL DEFAULT '',
            leave_paid INTEGER NOT NULL DEFAULT 0,
            overtime_minutes INTEGER NOT NULL DEFAULT 0,
            created_by INTEGER,
            updated_by INTEGER,
            UNIQUE(employee_id, work_date),
            FOREIGN KEY(employee_id) REFERENCES employees(id) ON DELETE RESTRICT
          )
        ''');
        await db.execute('''
          CREATE TABLE advances (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            employee_id INTEGER NOT NULL,
            amount REAL NOT NULL,
            advance_date TEXT NOT NULL,
            reason TEXT NOT NULL DEFAULT '',
            created_by INTEGER,
            updated_by INTEGER,
            FOREIGN KEY(employee_id) REFERENCES employees(id) ON DELETE RESTRICT
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_attendance_date ON attendance(work_date)',
        );
        await db.execute(
          'CREATE INDEX idx_advances_date ON advances(advance_date)',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createUsersTable(db);
          await db.execute('ALTER TABLE attendance ADD COLUMN created_by INTEGER');
          await db.execute('ALTER TABLE attendance ADD COLUMN updated_by INTEGER');
          await db.execute('ALTER TABLE advances ADD COLUMN created_by INTEGER');
          await db.execute('ALTER TABLE advances ADD COLUMN updated_by INTEGER');
        }
      },
    );
    return _database!;
  }

  Future<void> _createUsersTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE app_users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL COLLATE NOCASE UNIQUE,
        display_name TEXT NOT NULL,
        password_salt TEXT NOT NULL,
        password_hash TEXT NOT NULL,
        role TEXT NOT NULL CHECK (role IN ('admin', 'user')),
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL
      )
    ''');
  }

  void _requireSignedIn() => AuthSession.instance.requireSignedIn();
  void _requireAdmin() => AuthSession.instance.requireAdmin();

  Future<bool> hasAppUsers() async {
    final db = await database;
    final count = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM app_users')) ?? 0;
    return count > 0;
  }

  Future<int> createInitialAdmin({
    required String username,
    required String displayName,
    required String passwordSalt,
    required String passwordHash,
  }) async {
    final db = await database;
    return db.transaction((txn) async {
      final count = Sqflite.firstIntValue(await txn.rawQuery('SELECT COUNT(*) FROM app_users')) ?? 0;
      if (count > 0) throw StateError('An administrator account has already been created.');
      return txn.insert('app_users', {
        'username': username,
        'display_name': displayName,
        'password_salt': passwordSalt,
        'password_hash': passwordHash,
        'role': 'admin',
        'is_active': 1,
        'created_at': DateTime.now().toIso8601String(),
      });
    });
  }

  Future<Map<String, Object?>?> findAppUserForLogin(String username) async {
    final db = await database;
    final rows = await db.query(
      'app_users',
      where: 'username = ?',
      whereArgs: [username],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<List<AppUser>> getAppUsers() async {
    _requireAdmin();
    final db = await database;
    final rows = await db.query('app_users', orderBy: 'role ASC, display_name COLLATE NOCASE ASC');
    return rows.map(AppUser.fromMap).toList();
  }

  Future<int> createAppUser({
    required String username,
    required String displayName,
    required String passwordSalt,
    required String passwordHash,
  }) async {
    _requireAdmin();
    final db = await database;
    return db.insert('app_users', {
      'username': username,
      'display_name': displayName,
      'password_salt': passwordSalt,
      'password_hash': passwordHash,
      'role': 'user',
      'is_active': 1,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> updateAppUserPassword({
    required int userId,
    required String passwordSalt,
    required String passwordHash,
  }) async {
    _requireAdmin();
    final db = await database;
    final count = await db.update(
      'app_users',
      {'password_salt': passwordSalt, 'password_hash': passwordHash},
      where: 'id = ?',
      whereArgs: [userId],
    );
    if (count == 0) throw StateError('User account was not found.');
  }

  Future<void> setAppUserActive({required int userId, required bool isActive}) async {
    _requireAdmin();
    final db = await database;
    final count = await db.update(
      'app_users',
      {'is_active': isActive ? 1 : 0},
      where: 'id = ?',
      whereArgs: [userId],
    );
    if (count == 0) throw StateError('User account was not found.');
  }

  Future<int> saveEmployee(Employee employee) async {
    _requireAdmin();
    final db = await database;
    final values = employee.toMap()..remove('id');
    if (employee.id == null) {
      values['created_at'] = DateTime.now().toIso8601String();
      return db.insert('employees', values);
    }
    await db.update(
      'employees',
      values,
      where: 'id = ?',
      whereArgs: [employee.id],
    );
    return employee.id!;
  }

  Future<List<Employee>> getEmployees({bool activeOnly = true}) async {
    final db = await database;
    final rows = await db.query(
      'employees',
      where: activeOnly ? 'is_active = 1' : null,
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(Employee.fromMap).toList();
  }

  Future<Employee?> getEmployee(int id) async {
    final db = await database;
    final rows = await db.query('employees', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Employee.fromMap(rows.first);
  }

  Future<void> deactivateEmployee(int id) async {
    _requireAdmin();
    final db = await database;
    await db.update('employees', {'is_active': 0}, where: 'id = ?', whereArgs: [id]);
  }

  Future<AttendanceRecord?> getAttendanceForEmployeeDate(
    int employeeId,
    String workDate,
  ) async {
    final db = await database;
    final rows = await db.query(
      'attendance',
      where: 'employee_id = ? AND work_date = ?',
      whereArgs: [employeeId, workDate],
      limit: 1,
    );
    return rows.isEmpty ? null : AttendanceRecord.fromMap(rows.first);
  }

  Future<AttendanceRecord?> getCurrentAttendance(int employeeId) async {
    // Prefer an unfinished overnight shift from yesterday so a new leave or
    // attendance record for today cannot hide the open punch that needs closing.
    final yesterday = _dateKey(DateTime.now().subtract(const Duration(days: 1)));
    final db = await database;
    final openRows = await db.query(
      'attendance',
      where: 'employee_id = ? AND work_date = ? AND check_in IS NOT NULL AND check_out IS NULL',
      whereArgs: [employeeId, yesterday],
      limit: 1,
    );
    if (openRows.isNotEmpty) return AttendanceRecord.fromMap(openRows.first);

    final today = _dateKey(DateTime.now());
    return getAttendanceForEmployeeDate(employeeId, today);
  }

  Future<void> recordCheckIn({
    required int employeeId,
    required DateTime at,
    required String photoPath,
  }) async {
    _requireSignedIn();
    final db = await database;
    final date = _dateKey(at);
    final priorOpen = await getCurrentAttendance(employeeId);
    if (priorOpen != null && priorOpen.workDate != date && priorOpen.checkIn != null && priorOpen.checkOut == null) {
      throw StateError('Complete the previous shift check-out before recording a new check-in.');
    }
    final existing = await getAttendanceForEmployeeDate(employeeId, date);
    if (existing != null && existing.status == 'leave') {
      throw StateError('This employee is already marked on leave for this date.');
    }
    if (existing?.checkIn != null) {
      throw StateError('Check-in has already been recorded for this employee today.');
    }
    if (existing != null && !AuthSession.instance.isAdmin) {
      throw StateError('Only an administrator can change an existing attendance entry.');
    }
    if (existing == null) {
      await db.insert('attendance', {
        'employee_id': employeeId,
        'work_date': date,
        'status': 'present',
        'check_in': at.toIso8601String(),
        'check_in_photo': photoPath,
        'created_by': AuthSession.instance.currentUser!.id,
      });
    } else {
      await db.update(
        'attendance',
        {
          'status': 'present',
          'check_in': at.toIso8601String(),
          'check_in_photo': photoPath,
          'reason': '',
          'leave_paid': 0,
          'updated_by': AuthSession.instance.currentUser!.id,
        },
        where: 'id = ?',
        whereArgs: [existing.id],
      );
    }
  }

  Future<int> recordCheckOut({
    required int employeeId,
    required DateTime at,
    required String photoPath,
    required double standardHours,
  }) async {
    _requireSignedIn();
    final db = await database;
    final existing = await getCurrentAttendance(employeeId);
    if (existing == null || existing.checkIn == null) {
      throw StateError('Record a check-in before recording check-out.');
    }
    if (existing.checkOut != null) {
      throw StateError('Check-out has already been recorded for this employee today.');
    }
    final startedAt = DateTime.parse(existing.checkIn!);
    final workedMinutes = at.difference(startedAt).inMinutes;
    if (workedMinutes <= 0) {
      throw StateError('Check-out time must be after check-in time.');
    }
    final scheduledMinutes = (standardHours * 60).round();
    final overtime = workedMinutes > scheduledMinutes
        ? workedMinutes - scheduledMinutes
        : 0;
    await db.update(
      'attendance',
      {
        'check_out': at.toIso8601String(),
        'check_out_photo': photoPath,
        'overtime_minutes': overtime,
        'updated_by': AuthSession.instance.currentUser!.id,
      },
      where: 'id = ?',
      whereArgs: [existing.id],
    );
    return overtime;
  }

  Future<void> markLeave({
    required int employeeId,
    required DateTime date,
    required String reason,
    required bool paid,
  }) async {
    _requireSignedIn();
    final db = await database;
    final key = _dateKey(date);
    final existing = await getAttendanceForEmployeeDate(employeeId, key);
    if (existing != null && !AuthSession.instance.isAdmin) {
      throw StateError('An attendance entry already exists for this date. Only an administrator can change it.');
    }
    if (existing?.checkIn != null) {
      throw StateError('This employee has already checked in. Use half-day status instead.');
    }
    await db.insert(
      'attendance',
      {
        'employee_id': employeeId,
        'work_date': key,
        'status': 'leave',
        'reason': reason,
        'leave_paid': paid ? 1 : 0,
        'created_by': AuthSession.instance.currentUser!.id,
        'updated_by': AuthSession.instance.currentUser!.id,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> markHalfDay({
    required int employeeId,
    required DateTime date,
    required String reason,
  }) async {
    _requireSignedIn();
    final db = await database;
    final key = _dateKey(date);
    final existing = await getAttendanceForEmployeeDate(employeeId, key);
    if (existing != null && !AuthSession.instance.isAdmin) {
      throw StateError('An attendance entry already exists for this date. Only an administrator can change it.');
    }
    if (existing == null) {
      await db.insert('attendance', {
        'employee_id': employeeId,
        'work_date': key,
        'status': 'half_day',
        'reason': reason,
        'created_by': AuthSession.instance.currentUser!.id,
      });
    } else {
      await db.update(
        'attendance',
        {
          'status': 'half_day',
          'reason': reason,
          'leave_paid': 0,
          'updated_by': AuthSession.instance.currentUser!.id,
        },
        where: 'id = ?',
        whereArgs: [existing.id],
      );
    }
  }

  Future<void> addAdvance(AdvanceEntry advance) async {
    _requireSignedIn();
    final db = await database;
    final values = advance.toMap()..remove('id');
    values['created_by'] = AuthSession.instance.currentUser!.id;
    await db.insert('advances', values);
  }

  Future<void> updateAdvance(AdvanceEntry advance) async {
    _requireAdmin();
    if (advance.id == null) throw ArgumentError('Advance ID is required for an update.');
    final db = await database;
    final values = advance.toMap()..remove('id');
    values['updated_by'] = AuthSession.instance.currentUser!.id;
    final count = await db.update('advances', values, where: 'id = ?', whereArgs: [advance.id]);
    if (count == 0) throw StateError('Advance entry was not found.');
  }

  Future<void> deleteAdvance(int id) async {
    _requireAdmin();
    final db = await database;
    await db.delete('advances', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateAttendanceRecord(AttendanceRecord record) async {
    _requireAdmin();
    if (record.id == null) throw ArgumentError('Attendance ID is required for an update.');
    final db = await database;
    final values = record.toMap()..remove('id');
    values['updated_by'] = AuthSession.instance.currentUser!.id;
    final count = await db.update('attendance', values, where: 'id = ?', whereArgs: [record.id]);
    if (count == 0) throw StateError('Attendance entry was not found.');
  }

  Future<void> deleteAttendanceRecord(int id) async {
    _requireAdmin();
    final db = await database;
    await db.delete('attendance', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, Object?>>> getAdminAttendanceRows() async {
    _requireAdmin();
    final db = await database;
    return db.rawQuery('''
      SELECT a.*, e.name AS employee_name, u.username AS created_by_username,
             u2.username AS updated_by_username
      FROM attendance a
      JOIN employees e ON e.id = a.employee_id
      LEFT JOIN app_users u ON u.id = a.created_by
      LEFT JOIN app_users u2 ON u2.id = a.updated_by
      ORDER BY a.work_date DESC, e.name COLLATE NOCASE ASC
      LIMIT 150
    ''');
  }

  Future<List<Map<String, Object?>>> getAdminAdvanceRows() async {
    _requireAdmin();
    final db = await database;
    return db.rawQuery('''
      SELECT a.*, e.name AS employee_name, u.username AS created_by_username,
             u2.username AS updated_by_username
      FROM advances a
      JOIN employees e ON e.id = a.employee_id
      LEFT JOIN app_users u ON u.id = a.created_by
      LEFT JOIN app_users u2 ON u2.id = a.updated_by
      ORDER BY a.advance_date DESC, e.name COLLATE NOCASE ASC
      LIMIT 150
    ''');
  }

  Future<List<AdvanceEntry>> getAdvancesForMonth(
    int year,
    int month, {
    int? employeeId,
  }) async {
    final db = await database;
    final start = _dateKey(DateTime(year, month, 1));
    final end = _dateKey(DateTime(year, month + 1, 0));
    final rows = await db.query(
      'advances',
      where: employeeId == null
          ? 'advance_date BETWEEN ? AND ?'
          : 'advance_date BETWEEN ? AND ? AND employee_id = ?',
      whereArgs: employeeId == null
          ? [start, end]
          : [start, end, employeeId],
      orderBy: 'advance_date ASC',
    );
    return rows.map(AdvanceEntry.fromMap).toList();
  }

  Future<List<AttendanceRecord>> getAttendanceForMonth(
    int year,
    int month, {
    int? employeeId,
  }) async {
    final db = await database;
    final start = _dateKey(DateTime(year, month, 1));
    final end = _dateKey(DateTime(year, month + 1, 0));
    final rows = await db.query(
      'attendance',
      where: employeeId == null
          ? 'work_date BETWEEN ? AND ?'
          : 'work_date BETWEEN ? AND ? AND employee_id = ?',
      whereArgs: employeeId == null
          ? [start, end]
          : [start, end, employeeId],
      orderBy: 'work_date ASC',
    );
    return rows.map(AttendanceRecord.fromMap).toList();
  }

  Future<List<Map<String, Object?>>> getAttendanceReportRows(
    int year,
    int month,
  ) async {
    final db = await database;
    final start = _dateKey(DateTime(year, month, 1));
    final end = _dateKey(DateTime(year, month + 1, 0));
    return db.rawQuery('''
      SELECT a.*, e.name AS employee_name, e.role AS employee_role,
             e.shift_name AS employee_shift
      FROM attendance a
      JOIN employees e ON e.id = a.employee_id
      WHERE a.work_date BETWEEN ? AND ?
      ORDER BY a.work_date ASC, e.name COLLATE NOCASE ASC
    ''', [start, end]);
  }

  Future<List<Map<String, Object?>>> getAdvanceReportRows(
    int year,
    int month,
  ) async {
    final db = await database;
    final start = _dateKey(DateTime(year, month, 1));
    final end = _dateKey(DateTime(year, month + 1, 0));
    return db.rawQuery('''
      SELECT a.*, e.name AS employee_name
      FROM advances a
      JOIN employees e ON e.id = a.employee_id
      WHERE a.advance_date BETWEEN ? AND ?
      ORDER BY a.advance_date ASC, e.name COLLATE NOCASE ASC
    ''', [start, end]);
  }

  Future<Map<String, int>> getDashboardCounts(DateTime date) async {
    final db = await database;
    final key = _dateKey(date);
    final active = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM employees WHERE is_active = 1'),
        ) ??
        0;
    final present = Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM attendance WHERE work_date = ? AND check_in IS NOT NULL AND status != 'leave'",
            [key],
          ),
        ) ??
        0;
    final checkedOut = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM attendance WHERE work_date = ? AND check_out IS NOT NULL',
            [key],
          ),
        ) ??
        0;
    return {'employees': active, 'present': present, 'checkedOut': checkedOut};
  }

  static String dateKey(DateTime date) => _dateKey(date);

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}
