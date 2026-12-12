import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exceptions.dart';
import '../data/auth_repository.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required this._authRepository,
    this._onSessionCleared,
  }) : super(const AuthState());

  final AuthRepository _authRepository;
  final void Function()? _onSessionCleared;

  /// Checks `flutter_secure_storage` for a saved JWT and validates it via
  /// `GET /api/auth/me`. Restores the user session if still valid.
  Future<void> restoreSession() async {
    emit(state.copyWith(status: AuthStatus.checking, clearError: true));
    try {
      final user = await _authRepository.restoreSession();
      if (isClosed) return;
      if (user == null) {
        emit(const AuthState(status: AuthStatus.unauthenticated));
        return;
      }
      emit(
        AuthState(
          status: AuthStatus.authenticated,
          userId: user.id,
          name: user.name,
          email: user.email,
          role: user.role,
        ),
      );
    } on ApiException {
      if (isClosed) return;
      emit(const AuthState(status: AuthStatus.unauthenticated));
    } catch (_) {
      if (isClosed) return;
      emit(const AuthState(status: AuthStatus.unauthenticated));
    }
  }

  Future<UserRole?> signIn({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      emit(
        state.copyWith(
          status: AuthStatus.failure,
          errorMessage: 'Please enter a valid hospital email address.',
        ),
      );
      return null;
    }
    if (password.trim().length < 4) {
      emit(
        state.copyWith(
          status: AuthStatus.failure,
          errorMessage: 'Please enter a password (at least 4 characters).',
        ),
      );
      return null;
    }

    emit(state.copyWith(status: AuthStatus.authenticating, clearError: true));

    try {
      final user = await _authRepository.signIn(
        email: trimmedEmail,
        password: password,
      );
      if (isClosed) return null;

      emit(
        AuthState(
          status: AuthStatus.authenticated,
          userId: user.id,
          name: user.name,
          email: user.email,
          role: user.role,
        ),
      );
      return user.role;
    } on ApiException catch (e) {
      if (isClosed) return null;
      emit(
        state.copyWith(
          status: AuthStatus.failure,
          errorMessage: e.message,
        ),
      );
      return null;
    } catch (_) {
      if (isClosed) return null;
      emit(
        state.copyWith(
          status: AuthStatus.failure,
          errorMessage: 'Could not sign in right now. Please try again.',
        ),
      );
      return null;
    }
  }

  void clearError() {
    if (state.errorMessage != null) {
      emit(
        state.copyWith(
          status: AuthStatus.unauthenticated,
          clearError: true,
        ),
      );
    }
  }

  /// Triggered automatically when [AuthInterceptor] detects a `401` on a
  /// protected endpoint.
  void handleUnauthorized() {
    if (isClosed) return;
    _onSessionCleared?.call();
    emit(
      const AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: 'Your session expired. Please sign in again.',
      ),
    );
  }

  Future<void> signOut() async {
    await _authRepository.signOut();
    _onSessionCleared?.call();
    if (isClosed) return;
    emit(const AuthState(status: AuthStatus.unauthenticated));
  }
}
