import 'package:equatable/equatable.dart';

/// المستخدم المسجَّل: يأتي من data.user في رد الدخول
class AuthUser extends Equatable {
  final int? id;
  final String name;
  final String email;
  final String role; // passenger أو staff

  const AuthUser({
    this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  bool get isStaff => role == 'staff';

  @override
  List<Object?> get props => [id, name, email, role];
}