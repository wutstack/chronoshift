import 'dart:async';

import 'package:chronoshifts/features/sync/data/project_sync_service.dart';
import 'package:chronoshifts/features/sync/presentation/sync_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

const _done = ProjectSyncResult(rejected: 0, skippedOwner: 0);

void main() {
  test('whenIdle คืนทันทีเมื่อไม่มีซิงก์วิ่งอยู่', () async {
    final cubit = SyncCubit.forTest(() async => _done);
    addTearDown(cubit.close);

    await cubit.whenIdle();

    expect(cubit.state.status, SyncStatus.idle);
  });

  test('whenIdle รอซิงก์ที่กำลังวิ่งจนจบ', () async {
    final gate = Completer<ProjectSyncResult>();
    final cubit = SyncCubit.forTest(() => gate.future);
    addTearDown(cubit.close);
    unawaited(cubit.syncNow());

    var idle = false;
    unawaited(cubit.whenIdle().then((_) => idle = true));
    await pumpEventQueue();
    expect(idle, isFalse);
    expect(cubit.state.status, SyncStatus.syncing);

    gate.complete(_done);
    await pumpEventQueue();

    expect(idle, isTrue);
    expect(cubit.state.status, SyncStatus.idle);
  });

  test('whenIdle รอรอบที่ถูกสั่งต่อทันทีหลังรอบก่อนจบ', () async {
    final gates = [
      Completer<ProjectSyncResult>(),
      Completer<ProjectSyncResult>(),
    ];
    var calls = 0;
    late SyncCubit cubit;
    cubit = SyncCubit.forTest(() => gates[calls++].future);
    addTearDown(cubit.close);
    unawaited(cubit.syncNow().then((_) => unawaited(cubit.syncNow())));

    var idle = false;
    unawaited(cubit.whenIdle().then((_) => idle = true));
    gates[0].complete(_done);
    await pumpEventQueue();
    expect(calls, 2);
    expect(idle, isFalse);

    gates[1].complete(_done);
    await pumpEventQueue();
    expect(idle, isTrue);
  });

  test('ซิงก์ล้มเหลว whenIdle ก็ยังจบ', () async {
    final cubit = SyncCubit.forTest(() async => throw Exception('offline'));
    addTearDown(cubit.close);
    unawaited(cubit.syncNow());

    await cubit.whenIdle();

    expect(cubit.state.status, SyncStatus.failed);
  });
}
