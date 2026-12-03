import 'package:chronoshifts/features/auth/domain/auth_session.dart';

enum AuthSignInOutcome { success, cancelled }

abstract interface class AuthRepository {
  AppAuthSession get currentSession;

  Future<AppAuthSession> restoreSession();

  /// Session changes after [restoreSession], never the restored session
  /// itself, and never an error: a network failure is not an identity change.
  Stream<AppAuthSession> watchSession();

  Future<AppAuthSession> refreshSession();

  Future<AuthSignInOutcome> signInWithGoogle();

  Future<void> signOut();

  /// ลบบัญชีและข้อมูลทั้งหมดบน cloud แล้วล้าง session บนเครื่องนี้
  ///
  /// โยน error เมื่อ server ไม่ได้ยืนยันการลบ กรณีนั้น session ต้องอยู่ครบ
  /// ไม่ล้างแถวข้อมูลบนเครื่อง ผู้เรียกต้องทำเอง
  Future<void> deleteAccount();
}
