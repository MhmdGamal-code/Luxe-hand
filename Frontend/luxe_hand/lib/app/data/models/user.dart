class AppUser {
  const AppUser({required this.id, required this.name, required this.email, required this.phone, required this.role});

  final String id;
  final String name;
  final String email;
  final String phone;
  final String role;

  bool get isAdmin => role == 'admin';

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        email: json['email']?.toString() ?? '',
        phone: json['phone']?.toString() ?? '',
        role: json['role']?.toString() ?? 'customer',
      );
}
