import 'package:islamic_app/core/entities/user_entity.dart';
import 'package:islamic_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class SignInWithEmailUseCase {
  final AuthRepository repository;

  SignInWithEmailUseCase(this.repository);

  Future<User> call({required String email, required String password}) async {
    return await repository.signInWithEmail(email: email, password: password);
  }
}
