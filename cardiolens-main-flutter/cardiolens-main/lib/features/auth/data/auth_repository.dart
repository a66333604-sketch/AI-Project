import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../core/storage/secure_token_storage.dart';
import 'models/login_response_model.dart';
import 'models/user_model.dart';

/// Contract for CardioLens authentication & JWT session persistence.
abstract interface class AuthRepository {
  Future<UserModel> signIn({
    required String email,
    required String password,
  });

  Future<UserModel?> restoreSession();

  Future<void> signOut();
}

/// Remote authentication repository backed by `POST /api/auth/login`,
/// `GET /api/auth/me`, and [TokenStorage] (`flutter_secure_storage`).
class RemoteAuthRepository implements AuthRepository {
  const RemoteAuthRepository({
    required this._apiClient,
    required this._tokenStorage,
  });

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  @override
  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    final json = await _apiClient.postJson(
      ApiConfig.loginPath,
      data: <String, dynamic>{
        'email': email.trim(),
        'password': password,
      },
    );

    final loginResponse = LoginResponseModel.fromJson(json);
    await _tokenStorage.saveAccessToken(loginResponse.accessToken);
    return loginResponse.user;
  }

  @override
  Future<UserModel?> restoreSession() async {
    final hasToken = await _tokenStorage.hasAccessToken();
    if (!hasToken) return null;

    try {
      final json = await _apiClient.getJson(ApiConfig.mePath);
      return UserModel.fromJson(json);
    } on UnauthorizedException {
      await _tokenStorage.clearSession();
      return null;
    }
  }

  @override
  Future<void> signOut() async {
    await _tokenStorage.clearSession();
  }
}
