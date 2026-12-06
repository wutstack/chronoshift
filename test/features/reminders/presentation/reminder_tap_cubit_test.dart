import 'dart:async';

import 'package:chronoshifts/core/notifications/notification_gateway.dart';
import 'package:chronoshifts/features/reminders/domain/reminder.dart';
import 'package:chronoshifts/features/reminders/presentation/reminder_tap_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _TapGateway extends NoopNotificationGateway {
  _TapGateway({this.launch});

  final String? launch;
  final controller = StreamController<String>.broadcast();

  @override
  Future<String?> launchPayload() async => launch;

  @override
  Stream<String> get taps => controller.stream;
}

void main() {
  test('แอปเปิดเพราะแตะแจ้งเตือน ปลายทางรออยู่ให้ shell หยิบ', () async {
    final cubit = ReminderTapCubit();
    final gateway = _TapGateway(launch: 'agenda:2026-12-10');

    await cubit.attach(gateway);

    expect(cubit.state, AgendaTarget(DateTime(2026, 12, 10)));
    cubit.consume();
    expect(cubit.state, isNull);

    await cubit.close();
    await gateway.controller.close();
  });

  test('แตะตอนแอปเปิดอยู่ได้ปลายทางทันที อ่านไม่ออกไม่สนใจ', () async {
    final cubit = ReminderTapCubit();
    final gateway = _TapGateway();
    await cubit.attach(gateway);
    expect(cubit.state, isNull);

    gateway.controller
      ..add('ไม่รู้จัก')
      ..add('agenda:2026-12-07');
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state, AgendaTarget(DateTime(2026, 12, 7)));

    await cubit.close();
    await gateway.controller.close();
  });

  test('attach ซ้ำไม่ฟังซ้อน ปิดแล้วเลิกฟัง', () async {
    final cubit = ReminderTapCubit();
    final gateway = _TapGateway();

    await cubit.attach(gateway);
    await cubit.attach(gateway);
    await cubit.close();

    expect(gateway.controller.hasListener, isFalse);
    gateway.controller.add('agenda:2026-12-07');
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state, isNull);

    await gateway.controller.close();
  });
}
