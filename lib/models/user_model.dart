class User {
  final String? id;
  final String fullName;
  final String email;
  final String phone;
  final String username;
  final String role;

  const User({
    this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.username,
    this.role = 'user',
  });

  factory User.fromMap(Map<String, dynamic> map) => User(
        id: map['id'] as String?,
        fullName: map['full_name'] as String? ?? '',
        email: map['email'] as String? ?? '',
        phone: map['phone'] as String? ?? '',
        username: map['username'] as String? ?? '',
        role: map['role'] as String? ?? 'user',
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

  User copyWith({
    String? id,
    String? fullName,
    String? email,
    String? phone,
    String? username,
    String? role,
  }) {
    return User(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      username: username ?? this.username,
      role: role ?? this.role,
    );
  }
}
