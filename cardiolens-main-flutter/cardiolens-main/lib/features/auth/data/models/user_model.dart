import 'package:equatable/equatable.dart';

import '../../view_model/auth_state.dart';

/// Matches OpenAPI `UserResponse`: `{ id, name, email, role }`.
class UserModel extends Equatable {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  final int id;
  final String name;
  final String email;
  final UserRole role;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawRole = (json['role'] as String? ?? '').trim().toUpperCase();
    final role = switch (rawRole) {
      'AUDITOR' => UserRole.auditor,
      'DOCTOR' => UserRole.clinician,
      _ => throw FormatException('Unsupported user role: $rawRole'),
    };

    return UserModel(
      id: (json['id'] as num).toInt(),
      name: (json['name'] as String? ?? '').trim(),
      email: (json['email'] as String? ?? '').trim(),
      role: role,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'email': email,
        'role': role == UserRole.auditor ? 'AUDITOR' : 'DOCTOR',
      };

  @override
  List<Object?> get props => [id, name, email, role];
}
