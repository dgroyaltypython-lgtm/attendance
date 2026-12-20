class AppUser {
  const AppUser({
    required this.id,
    required this.username,
    required this.displayName,
    required this.role,
    required this.isActive,
    required this.createdAt,
  });

  final int id;
  final String username;
  final String displayName;
  final String role;
  final bool isActive;
  final String createdAt;

  bool get isAdmin => role == 'admin';

  factory AppUser.fromMap(Map<String, Object?> map) => AppUser(
        id: map['id'] as int,
        username: map['username'] as String,
        displayName: (map['display_name'] as String?) ?? (map['username'] as String),
        role: map['role'] as String,
        isActive: (map['is_active'] as int? ?? 1) == 1,
        createdAt: (map['created_at'] as String?) ?? '',
      );
}
