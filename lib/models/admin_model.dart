class Admin {
  final String? id;
  final String fullName;
  final String email;
  final String phone;
  final String username;
  final String role;

  const Admin({
    this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.username,
    this.role = 'admin',
  });

  factory Admin.fromMap(Map<String, dynamic> map) => Admin(
        id: map['id'] as String?,
        fullName: map['full_name'] as String? ?? '',
        email: map['email'] as String? ?? '',
        phone: map['phone'] as String? ?? '',
        username: map['username'] as String? ?? '',
        role: map['role'] as String? ?? 'admin',
      );

  Map<String, dynamic> toInsertMap() => {
        'full_name': fullName,
        'email': email,
        'phone': phone,
        'username': username,
        'role': role,
      };

  Map<String, dynamic> toUpdateMap() => {
        'full_name': fullName,
        'email': email,
        'phone': phone,
        'username': username,
      };

  Admin copyWith({
    String? id,
    String? fullName,
    String? email,
    String? phone,
    String? username,
    String? role,
  }) {
    return Admin(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      username: username ?? this.username,
      role: role ?? this.role,
    );
  }
}
