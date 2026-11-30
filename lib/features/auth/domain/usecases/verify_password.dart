import 'package:islamic_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class VerifyPasswordResetOtpUseCase {
  final AuthRepository repository;

  VerifyPasswordResetOtpUseCase(this.repository);

  Future<void> call({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    return await repository.verifyPasswordResetOtp(
      email: email,
      token: token,
      newPassword: newPassword,
    );
  }
}
