import 'package:chronoshifts/features/auth/domain/auth_user.dart';

enum AuthSignInOutcome { success, cancelled }

abstract interface class AuthRepository {
  AppAuthUser? get currentUser;

  Stream<AppAuthUser?> watchUser();

  Future<AuthSignInOutcome> signInWithGoogle();

  Future<void> signOut();
}
