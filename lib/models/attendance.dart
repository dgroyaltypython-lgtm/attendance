class AttendanceRecord {
  const AttendanceRecord({
    this.id,
    required this.employeeId,
    required this.workDate,
    required this.status,
    this.checkIn,
    this.checkInPhoto,
    this.checkOut,
    this.checkOutPhoto,
    this.reason = '',
    this.leavePaid = false,
    this.overtimeMinutes = 0,
  });

  final int? id;
  final int employeeId;
  final String workDate; // yyyy-MM-dd
  final String status; // present, half_day, leave
  final String? checkIn;
  final String? checkInPhoto;
  final String? checkOut;
  final String? checkOutPhoto;
  final String reason;
  final bool leavePaid;
  final int overtimeMinutes;

  Map<String, Object?> toMap() => {
        'id': id,
        'employee_id': employeeId,
        'work_date': workDate,
        'status': status,
        'check_in': checkIn,
        'check_in_photo': checkInPhoto,
        'check_out': checkOut,
        'check_out_photo': checkOutPhoto,
        'reason': reason,
        'leave_paid': leavePaid ? 1 : 0,
        'overtime_minutes': overtimeMinutes,
      };

  factory AttendanceRecord.fromMap(Map<String, Object?> map) =>
      AttendanceRecord(
        id: map['id'] as int?,
        employeeId: map['employee_id'] as int,
        workDate: map['work_date'] as String,
        status: map['status'] as String,
        checkIn: map['check_in'] as String?,
        checkInPhoto: map['check_in_photo'] as String?,
        checkOut: map['check_out'] as String?,
        checkOutPhoto: map['check_out_photo'] as String?,
        reason: (map['reason'] as String?) ?? '',
        leavePaid: (map['leave_paid'] as int? ?? 0) == 1,
        overtimeMinutes: (map['overtime_minutes'] as int?) ?? 0,
      );
}
