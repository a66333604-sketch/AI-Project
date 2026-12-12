import 'package:equatable/equatable.dart';

import 'user_model.dart';

/// Matches OpenAPI `LoginResponse`: `{ access_token, token_type, user }`.
class LoginResponseModel extends Equatable {
  const LoginResponseModel({
    required this.accessToken,
    required this.tokenType,
    required this.user,
  });

  final String accessToken;
  final String tokenType;
  final UserModel user;

  factory LoginResponseModel.fromJson(Map<String, dynamic> json) {
    final token = (json['access_token'] as String? ?? '').trim();
    if (token.isEmpty) {
      throw const FormatException('Missing access_token in LoginResponse');
    }
    final userMap = json['user'];
    if (userMap is! Map<String, dynamic>) {
      throw const FormatException('Missing user object in LoginResponse');
    }

    return LoginResponseModel(
      accessToken: token,
      tokenType: (json['token_type'] as String? ?? 'bearer').trim(),
      user: UserModel.fromJson(userMap),
    );
  }

  @override
  List<Object?> get props => [accessToken, tokenType, user];
}
