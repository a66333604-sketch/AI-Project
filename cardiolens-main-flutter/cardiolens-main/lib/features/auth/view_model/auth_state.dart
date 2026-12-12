import 'package:equatable/equatable.dart';

enum UserRole {
  clinician,
  auditor;

  String get initials => this == UserRole.auditor ? 'Au' : 'Dr';
}

enum AuthStatus {
  checking,
  unauthenticated,
  authenticating,
  authenticated,
  failure,
}

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.unauthenticated,
    this.userId,
    this.name = '',
    this.email = '',
    this.role = UserRole.clinician,
    this.errorMessage,
  });

  final AuthStatus status;
  final int? userId;
  final String name;
  final String email;
  final UserRole role;
  final String? errorMessage;

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isCheckingSession => status == AuthStatus.checking;
  String get avatarInitials => role.initials;

  String get displayName => name.isNotEmpty
      ? name
      : (role == UserRole.auditor ? 'Clinical AI Auditor' : 'Doctor');

  AuthState copyWith({
    AuthStatus? status,
    int? userId,
    bool clearUserId = false,
    String? name,
    String? email,
    UserRole? role,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      userId: clearUserId ? null : (userId ?? this.userId),
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, userId, name, email, role, errorMessage];
}
