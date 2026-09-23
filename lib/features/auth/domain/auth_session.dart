import 'package:chronoshifts/features/auth/domain/auth_user.dart';

enum AppAuthSessionStatus { signedOut, authenticated, offline, revoked }

/// App-level view of the auth session.
///
/// `offline` means the provider session could not currently be verified, so
/// ChronoShift must keep the last locally established User dataset active.
/// Only `revoked` is authoritative enough to demote that dataset to Guest.
class AppAuthSession {
  const AppAuthSession._({required this.status, this.user});

  const AppAuthSession.signedOut()
    : this._(status: AppAuthSessionStatus.signedOut);

  const AppAuthSession.authenticated(AppAuthUser user)
    : this._(status: AppAuthSessionStatus.authenticated, user: user);

  const AppAuthSession.offline(AppAuthUser user)
    : this._(status: AppAuthSessionStatus.offline, user: user);

  const AppAuthSession.revoked() : this._(status: AppAuthSessionStatus.revoked);

  final AppAuthSessionStatus status;
  final AppAuthUser? user;
}
