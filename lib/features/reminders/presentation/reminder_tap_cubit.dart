import 'dart:async';

import 'package:chronoshifts/core/notifications/notification_gateway.dart';
import 'package:chronoshifts/features/reminders/domain/reminder.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// ปลายทางของแจ้งเตือนที่ผู้ใช้แตะ ซึ่งยังไม่ได้พาไป
///
/// แตะตอนแอปปิดอยู่ แอปต้องผ่าน splash ก่อนถึง shell ที่พาไปหน้าปลายทางได้
/// จึงเก็บไว้ที่นี่จน shell มาหยิบไป ([consume]) แตะตอนแอปเปิดอยู่ shell
/// ฟังแล้วพาไปทันที
class ReminderTapCubit extends Cubit<ReminderTarget?> {
  ReminderTapCubit() : super(null);

  StreamSubscription<String>? _taps;

  /// อ่านแจ้งเตือนที่เปิดแอปขึ้นมา แล้วฟังการแตะต่อจากนี้ เรียกครั้งเดียว
  Future<void> attach(NotificationGateway gateway) async {
    if (_taps != null || isClosed) return;
    _taps = gateway.taps.listen(_open);
    _open(await gateway.launchPayload());
  }

  void _open(String? payload) {
    final target = ReminderTarget.decode(payload);
    if (target != null && !isClosed) emit(target);
  }

  /// shell พาไปปลายทางแล้ว
  void consume() => emit(null);

  @override
  Future<void> close() async {
    await _taps?.cancel();
    return super.close();
  }
}
