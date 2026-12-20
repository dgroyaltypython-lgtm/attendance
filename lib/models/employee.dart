class Employee {
  const Employee({
    this.id,
    required this.name,
    required this.role,
    this.phone = '',
    required this.shiftName,
    required this.shiftStart,
    required this.shiftEnd,
    required this.salaryType,
    required this.baseSalary,
    required this.overtimeRate,
    required this.standardHours,
    this.isActive = true,
  });

  final int? id;
  final String name;
  final String role;
  final String phone;
  final String shiftName;
  final String shiftStart;
  final String shiftEnd;
  final String salaryType; // monthly or daily
  final double baseSalary;
  final double overtimeRate;
  final double standardHours;
  final bool isActive;

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'role': role,
        'phone': phone,
        'shift_name': shiftName,
        'shift_start': shiftStart,
        'shift_end': shiftEnd,
        'salary_type': salaryType,
        'base_salary': baseSalary,
        'overtime_rate': overtimeRate,
        'standard_hours': standardHours,
        'is_active': isActive ? 1 : 0,
      };

  factory Employee.fromMap(Map<String, Object?> map) => Employee(
        id: map['id'] as int?,
        name: map['name'] as String,
        role: map['role'] as String,
        phone: (map['phone'] as String?) ?? '',
        shiftName: map['shift_name'] as String,
        shiftStart: map['shift_start'] as String,
        shiftEnd: map['shift_end'] as String,
        salaryType: map['salary_type'] as String,
        baseSalary: (map['base_salary'] as num).toDouble(),
        overtimeRate: (map['overtime_rate'] as num).toDouble(),
        standardHours: (map['standard_hours'] as num).toDouble(),
        isActive: (map['is_active'] as int? ?? 1) == 1,
      );
}
