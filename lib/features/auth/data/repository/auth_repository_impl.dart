import 'package:google_sign_in/google_sign_in.dart';
import 'package:islamic_app/features/auth/data/datasource/auth_remote_datasource.dart';
import '../../domain/repositories/auth_repository.dart';
import 'package:islamic_app/core/entities/user_entity.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: AuthRepository)
class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;

  AuthRepositoryImpl(this._remoteDataSource);

  @override
  Future<User> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return await _remoteDataSource.signInWithEmail(
      email: email,
      password: password,
    );
  }

  @override
  Future<User> signUpWithEmail({
    required String email,
    required String password,
    required String name,
  }) async {
    return await _remoteDataSource.signUpWithEmail(
      email: email,
      password: password,
      name: name,
    );
  }

  @override
  Future<User> signInWithGoogle() async {
    final googleUser = await GoogleSignIn.instance.authenticate();
    final googleAuth = googleUser.authentication;
    final idToken = googleAuth.idToken;

    if (idToken == null) {
      throw 'No ID token found from Google Sign-In.';
    }

    final scopes = ['email', 'profile', 'openid'];
    final authorization = await googleUser.authorizationClient
        .authorizationForScopes(scopes);
    final accessToken = authorization?.accessToken;

    return await _remoteDataSource.signInWithGoogle(
      idToken: idToken,
      accessToken: accessToken,
    );
  }

  @override
  Future<void> signOut() async {
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await _remoteDataSource.signOut();
  }

  @override
  Future<void> resetPassword(String email) async {
    await _remoteDataSource.resetPassword(email);
  }

  @override
  Future<void> verifyPasswordResetOtp({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    await _remoteDataSource.verifyPasswordResetOtp(
      email: email,
      token: token,
      newPassword: newPassword,
    );
  }

  @override
  Future<User?> getCurrentUser() async {
    return await _remoteDataSource.getCurrentUser();
  }
}
