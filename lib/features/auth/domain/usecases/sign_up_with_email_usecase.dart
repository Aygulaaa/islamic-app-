import 'package:islamic_app/core/entities/user_entity.dart';
import 'package:islamic_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class SignUpWithEmailUseCase {
  final AuthRepository repository;

  SignUpWithEmailUseCase(this.repository);

  Future<User> call({
    required String email,
    required String password,
    required String name,
  }) async {
    return await repository.signUpWithEmail(
      email: email,
      password: password,
      name: name,
    );
  }
}
