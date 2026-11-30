import 'package:islamic_app/core/entities/user_entity.dart';
import 'package:islamic_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class SignInWithGoogleUseCase {
  final AuthRepository repository;

  SignInWithGoogleUseCase(this.repository);

  Future<User> call() async {
    return await repository.signInWithGoogle();
  }
}
