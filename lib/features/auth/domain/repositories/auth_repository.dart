import 'package:chronoshifts/features/auth/domain/auth_session.dart';

enum AuthSignInOutcome { success, cancelled }

abstract interface class AuthRepository {
  AppAuthSession get currentSession;

  Future<AppAuthSession> restoreSession();

  Stream<AppAuthSession> watchSession();

  Future<AppAuthSession> refreshSession();

  Future<AuthSignInOutcome> signInWithGoogle();

  Future<void> signOut();
}
