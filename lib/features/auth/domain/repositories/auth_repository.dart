import 'package:islamic_app/core/entities/user_entity.dart';

abstract class AuthRepository {
  Future<User> signInWithEmail({
    required String email,
    required String password,
  });

  Future<User> signUpWithEmail({
    required String email,
    required String password,
    required String name,
  });

  Future<User> signInWithGoogle();

  Future<void> signOut();

  Future<void> resetPassword(String email);

  Future<void> verifyPasswordResetOtp({
    required String email,
    required String token,
    required String newPassword,
  });

  Future<User?> getCurrentUser();
}
