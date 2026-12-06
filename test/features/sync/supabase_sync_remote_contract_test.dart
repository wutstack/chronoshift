import 'package:chronoshifts/features/sync/data/supabase_sync_remote.dart';
import 'package:chronoshifts/features/sync/domain/sync_remote.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _url = String.fromEnvironment('SUPABASE_TEST_URL');
const _anonKey = String.fromEnvironment('SUPABASE_TEST_ANON_KEY');

/// client ของเทสต์ใช้ implicit flow
///
/// ค่าเริ่มต้นของ gotrue คือ PKCE ซึ่ง `signUp` ต้องมี asyncStorage ไว้เก็บ
/// code verifier ตัวแอปได้มาจาก `Supabase.initialize` แต่ `SupabaseClient`
/// ที่สร้างตรง ๆ ไม่มี จึงล้มที่ assert ก่อนถึงการ sync เทสต์นี้สมัครด้วย
/// อีเมลกับ Supabase ในเครื่องโดยไม่มีการ redirect จึงไม่ต้องใช้ PKCE
/// (docs/troubleshooting/contract-test-pkce-async-storage.md)
SupabaseClient _client() => SupabaseClient(
  _url,
  _anonKey,
  authOptions: const AuthClientOptions(authFlowType: AuthFlowType.implicit),
);

Future<void> _authenticate(SupabaseClient client, String email) async {
  const password = 'ChronoShift-contract-123!';
  try {
    await client.auth.signUp(email: email, password: password);
  } on AuthException {
    await client.auth.signInWithPassword(email: email, password: password);
  }
}

SyncProject _project({
  required String id,
  required String userId,
  required String name,
  required DateTime updatedAt,
  DateTime? deletedAt,
}) => SyncProject(
  id: id,
  userId: userId,
  name: name,
  color: 'green',
  createdAt: DateTime.utc(2026),
  updatedAt: updatedAt,
  deletedAt: deletedAt,
);

void main() {
  final skip = _url.isEmpty || _anonKey.isEmpty
      ? 'Requires local Supabase contract-test dart-defines.'
      : false;

  test(
    'SupabaseSyncRemote matches Project sync contract',
    () async {
      final clientA = _client();
      final clientB = _client();
      addTearDown(clientA.dispose);
      addTearDown(clientB.dispose);

      await _authenticate(clientA, 'sync-contract-a@chronoshift.local');
      await _authenticate(clientB, 'sync-contract-b@chronoshift.local');
      final userA = clientA.auth.currentUser!.id;
      final userB = clientB.auth.currentUser!.id;
      final remoteA = SupabaseSyncRemote(client: clientA, pageSize: 1);
      final remoteB = SupabaseSyncRemote(client: clientB, pageSize: 1);
      final newer = DateTime.utc(2026, 9, 29, 8);
      final older = newer.subtract(const Duration(hours: 1));

      final outcomes = await remoteA.push(SyncTable.projects, [
        _project(
          id: '11111111-1111-4111-8111-111111111111',
          userId: userA,
          name: 'first',
          updatedAt: newer,
        ),
        _project(
          id: '22222222-2222-4222-8222-222222222222',
          userId: userA,
          name: 'second',
          updatedAt: newer,
        ),
      ]);
      expect(outcomes.every((outcome) => outcome.isAccepted), isTrue);

      final mixed = await remoteA.push(SyncTable.projects, [
        _project(
          id: '44444444-4444-4444-8444-444444444444',
          userId: userA,
          name: 'valid after batch failure',
          updatedAt: newer,
        ),
        _project(
          id: '55555555-5555-4555-8555-555555555555',
          userId: userB,
          name: 'wrong owner',
          updatedAt: newer,
        ),
      ]);
      expect(mixed, hasLength(2));
      expect(mixed.first.isAccepted, isTrue);
      expect(mixed.last.isAccepted, isFalse);
      expect(mixed.last.reason, isNotEmpty);

      final firstPull = await remoteA.pullSince(SyncTable.projects, null);
      expect(
        firstPull.projects.map((row) => row.name),
        containsAll(['first', 'second']),
      );
      expect(firstPull.nextCursor, isNotNull);

      final stale = await remoteA.push(SyncTable.projects, [
        _project(
          id: '11111111-1111-4111-8111-111111111111',
          userId: userA,
          name: 'stale',
          updatedAt: older,
          deletedAt: older,
        ),
      ]);
      expect(stale.single.isAccepted, isTrue);
      final afterStale = await remoteA.pullSince(
        SyncTable.projects,
        firstPull.nextCursor,
      );
      expect(
        afterStale.projects
            .where((row) => row.id == '11111111-1111-4111-8111-111111111111')
            .every((row) => row.name == 'first' && row.deletedAt == null),
        isTrue,
      );

      final tombstoneAt = newer.add(const Duration(hours: 1));
      await remoteA.push(SyncTable.projects, [
        _project(
          id: '11111111-1111-4111-8111-111111111111',
          userId: userA,
          name: 'first',
          updatedAt: tombstoneAt,
          deletedAt: tombstoneAt,
        ),
      ]);
      final tombstones = await remoteA.pullSince(
        SyncTable.projects,
        firstPull.nextCursor,
      );
      expect(
        tombstones.projects.any(
          (row) =>
              row.id == '11111111-1111-4111-8111-111111111111' &&
              row.deletedAt != null,
        ),
        isTrue,
      );

      await remoteB.push(SyncTable.projects, [
        _project(
          id: '33333333-3333-4333-8333-333333333333',
          userId: userB,
          name: 'other owner',
          updatedAt: newer,
        ),
      ]);
      final ownerAView = await remoteA.pullSince(SyncTable.projects, null);
      expect(ownerAView.projects.every((row) => row.userId == userA), isTrue);
      expect(
        ownerAView.projects.map((row) => row.name),
        isNot(contains('other owner')),
      );
    },
    skip: skip,
  );
  test(
    'SupabaseSyncRemote covers Task Event and Subscription tables',
    () async {
      final client = _client();
      addTearDown(client.dispose);
      await _authenticate(client, 'sync-contract-all@chronoshift.local');
      final userId = client.auth.currentUser!.id;
      final remote = SupabaseSyncRemote(client: client);
      final now = DateTime.utc(2026, 9, 30);
      const projectId = '99999999-9999-4999-8999-999999999999';
      await remote.push(SyncTable.projects, [
        SyncProject(
          id: projectId,
          userId: userId,
          name: 'parent',
          color: 'green',
          createdAt: now,
          updatedAt: now,
        ),
      ]);
      final rows = <SyncTable, SyncProject>{
        SyncTable.tasks: SyncProject(
          id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
          userId: userId,
          projectId: projectId,
          title: 'task',
          done: false,
          detail: '',
          note: '',
          createdAt: now,
          updatedAt: now,
        ),
        SyncTable.events: SyncProject(
          id: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
          userId: userId,
          projectId: projectId,
          title: 'event',
          eventDate: now,
          startTime: const Duration(hours: 9),
          endTime: const Duration(hours: 10),
          kind: 'online',
          meetingLink: '',
          travelMinutes: 30,
          reminderMinutes: 45,
          alarm: true,
          createdAt: now,
          updatedAt: now,
        ),
        SyncTable.subscriptions: SyncProject(
          id: 'cccccccc-cccc-4ccc-8ccc-cccccccccccc',
          userId: userId,
          name: 'sub',
          category: 'other',
          billingCycle: 'monthly',
          price: 99,
          currency: 'THB',
          nextBillingDate: now,
          payment: '',
          account: '',
          autoRenew: true,
          note: '',
          status: 'active',
          icon: 'netflix',
          reminderDays: 7,
          lastBilledDate: DateTime(2026, 12, 5),
          createdAt: now,
          updatedAt: now,
        ),
      };
      for (final entry in rows.entries) {
        final pushed = await remote.push(entry.key, [entry.value]);
        expect(pushed.single.isAccepted, isTrue);
        final pulled = await remote.pullSince(entry.key, null);
        expect(pulled.projects.any((row) => row.id == entry.value.id), isTrue);
      }

      final subId = rows[SyncTable.subscriptions]!.id;
      final pulledSub = (await remote.pullSince(
        SyncTable.subscriptions,
        null,
      )).projects.singleWhere((row) => row.id == subId);
      expect(pulledSub.icon, 'netflix');
      expect(pulledSub.reminderDays, 7);
      expect(pulledSub.lastBilledDate, DateTime(2026, 12, 5));

      final eventId = rows[SyncTable.events]!.id;
      final pulledEvent = (await remote.pullSince(
        SyncTable.events,
        null,
      )).projects.singleWhere((row) => row.id == eventId);
      expect(pulledEvent.reminderMinutes, 45);
      expect(pulledEvent.alarm, isTrue);

      // ตั้งไม่เตือนแล้วซิงก์ต้องได้ null กลับมา ไม่ใช่ค่าตั้งต้นของคอลัมน์
      final eventWithoutReminder = SyncProject(
        id: eventId,
        userId: userId,
        projectId: projectId,
        title: 'event',
        eventDate: now,
        startTime: const Duration(hours: 9),
        endTime: const Duration(hours: 10),
        kind: 'online',
        meetingLink: '',
        travelMinutes: 30,
        alarm: false,
        createdAt: now,
        updatedAt: now.add(const Duration(minutes: 1)),
      );
      final pushedEvent = await remote.push(SyncTable.events, [
        eventWithoutReminder,
      ]);
      expect(pushedEvent.single.isAccepted, isTrue);
      final eventAfterClear = (await remote.pullSince(
        SyncTable.events,
        null,
      )).projects.singleWhere((row) => row.id == eventId);
      expect(eventAfterClear.reminderMinutes, isNull);
      expect(eventAfterClear.alarm, isFalse);

      final cleared = SyncProject(
        id: subId,
        userId: userId,
        name: 'sub',
        category: 'other',
        billingCycle: 'monthly',
        price: 99,
        currency: 'THB',
        nextBillingDate: now,
        payment: '',
        account: '',
        autoRenew: true,
        note: '',
        status: 'active',
        createdAt: now,
        updatedAt: now.add(const Duration(minutes: 1)),
      );
      final pushedClear = await remote.push(SyncTable.subscriptions, [
        cleared,
      ]);
      expect(pushedClear.single.isAccepted, isTrue);
      final afterClear = (await remote.pullSince(
        SyncTable.subscriptions,
        null,
      )).projects.singleWhere((row) => row.id == cleared.id);
      expect(afterClear.icon, isNull);
      expect(afterClear.reminderDays, isNull);
      expect(afterClear.lastBilledDate, isNull);
    },
    skip: skip,
  );
}
