import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:islamic_app/features/auth/domain/usecases/sign_in_with_email_usecase.dart';
import 'package:islamic_app/features/auth/domain/usecases/sign_up_with_email_usecase.dart';
import 'package:islamic_app/features/auth/domain/usecases/sign_in_with_google_usecase.dart';
import 'package:islamic_app/features/auth/domain/usecases/sign_out_usecase.dart';
import 'package:islamic_app/features/auth/domain/usecases/reset_password_usecase.dart';
import 'package:islamic_app/features/auth/domain/usecases/verify_password.dart';
import 'package:islamic_app/features/auth/domain/usecases/get_current_user.dart';
import 'auth_state.dart';
import 'package:injectable/injectable.dart';

@injectable
class AuthCubit extends Cubit<AuthState> {
  final SignInWithEmailUseCase _signInWithEmailUseCase;
  final SignUpWithEmailUseCase _signUpWithEmailUseCase;
  final SignInWithGoogleUseCase _signInWithGoogleUseCase;
  final SignOutUseCase _signOutUseCase;
  final ResetPasswordUseCase _resetPasswordUseCase;
  final VerifyPasswordResetOtpUseCase _verifyPasswordResetOtpUseCase;
  final GetCurrentUserUseCase _getCurrentUserUseCase;

  AuthCubit(
    this._getCurrentUserUseCase,
    this._signInWithEmailUseCase,
    this._signUpWithEmailUseCase,
    this._signInWithGoogleUseCase,
    this._signOutUseCase,
    this._resetPasswordUseCase,
    this._verifyPasswordResetOtpUseCase,
  ) : super(AuthInitial());

  Future<void> checkCurrentUser() async {
    try {
      final user = await _getCurrentUserUseCase();
      if (user != null) {
        emit(AuthAuthenticated(user));
      } else {
        emit(AuthUnauthenticated());
      }
    } catch (e) {
      emit(AuthUnauthenticated());
    }
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    emit(AuthLoading());
    try {
      final user = await _signInWithEmailUseCase(
        email: email,
        password: password,
      );
      emit(AuthAuthenticated(user));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> signUpWithEmail({
    required String email,
    required String password,
    required String name,
  }) async {
    emit(AuthLoading());
    try {
      final user = await _signUpWithEmailUseCase(
        email: email,
        password: password,
        name: name,
      );
      emit(AuthAuthenticated(user));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> signInWithGoogle() async {
    emit(AuthLoading());
    try {
      final user = await _signInWithGoogleUseCase();
      emit(AuthAuthenticated(user));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> signOut() async {
    emit(AuthLoading());
    try {
      await _signOutUseCase();
      emit(AuthUnauthenticated());
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> resetPassword(String email) async {
    emit(AuthLoading());
    try {
      await _resetPasswordUseCase(email);
      emit(AuthPasswordResetEmailSent());
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> verifyOtp({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    emit(AuthLoading());
    try {
      await _verifyPasswordResetOtpUseCase(
        email: email,
        token: token,
        newPassword: newPassword,
      );
      emit(AuthOtpVerified());
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }
}
