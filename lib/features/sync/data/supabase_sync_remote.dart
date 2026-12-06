import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/features/sync/domain/sync_remote.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseSyncRemote implements SyncRemote {
  SupabaseSyncRemote({SupabaseClient? client, this.pageSize = 100})
    : _client = client ?? Supabase.instance.client;
  final SupabaseClient _client;
  final int pageSize;

  @override
  Future<List<SyncPushOutcome>> push(
    SyncTable table,
    List<SyncProject> rows,
  ) async {
    if (rows.isEmpty) return const [];
    try {
      await _client
          .from(table.name)
          .upsert(
            rows.map((row) => _toJson(table, row)).toList(),
          );
      return rows.map((row) => SyncPushOutcome.accepted(row.id)).toList();
    } on PostgrestException {
      final outcomes = <SyncPushOutcome>[];
      for (final row in rows) {
        try {
          await _client.from(table.name).upsert(_toJson(table, row));
          outcomes.add(SyncPushOutcome.accepted(row.id));
        } on PostgrestException catch (error) {
          outcomes.add(SyncPushOutcome.rejected(row.id, error.message));
        }
      }
      return outcomes;
    }
  }

  @override
  Future<SyncPullPage> pullSince(SyncTable table, DateTime? cursor) async {
    final rows = <SyncProject>[];
    final overlap = cursor?.toUtc().subtract(const Duration(seconds: 2));
    var offset = 0;
    var more = true;
    while (more) {
      final List<Map<String, dynamic>> response;
      if (overlap == null) {
        response = await _client
            .from(table.name)
            .select()
            .order('server_updated_at', ascending: true)
            .order('id', ascending: true)
            .range(offset, offset + pageSize - 1);
      } else {
        response = await _client
            .from(table.name)
            .select()
            .gt('server_updated_at', overlap.toIso8601String())
            .order('server_updated_at', ascending: true)
            .order('id', ascending: true)
            .range(offset, offset + pageSize - 1);
      }
      rows.addAll(response.map((json) => _fromJson(table, json)));
      more = response.length == pageSize;
      offset += pageSize;
    }
    var next = cursor;
    for (final row in rows) {
      final stamp = row.serverUpdatedAt;
      if (stamp != null && (next == null || stamp.isAfter(next))) next = stamp;
    }
    return SyncPullPage(projects: rows, nextCursor: next, hasMore: false);
  }

  Map<String, Object?> _base(SyncProject r) => {
    'id': r.id,
    'user_id': r.userId,
    'created_at': r.createdAt.toUtc().toIso8601String(),
    'updated_at': r.updatedAt.toUtc().toIso8601String(),
    'deleted_at': r.deletedAt?.toUtc().toIso8601String(),
    'sync_pending': false,
  };

  Map<String, Object?> _toJson(SyncTable table, SyncProject r) {
    final json = _base(r);
    switch (table) {
      case SyncTable.projects:
        json.addAll({
          'name': r.name,
          'color': r.color,
          'start_date': _date(r.startDate),
          'end_date': _date(r.endDate),
        });
      case SyncTable.tasks:
        json.addAll({
          'project_id': r.projectId,
          'title': r.title,
          'done': r.done,
          'start_date': _date(r.startDate),
          'end_date': _date(r.endDate),
          'detail': r.detail,
          'note': r.note,
        });
      case SyncTable.events:
        json.addAll({
          'project_id': r.projectId,
          'title': r.title,
          'event_date': _date(r.eventDate),
          'start_time': formatDayTime(r.startTime!),
          'end_time': formatDayTime(r.endTime!),
          'kind': r.kind,
          'meeting_link': r.meetingLink,
          'travel_minutes': r.travelMinutes,
          'reminder_minutes': r.reminderMinutes,
          'alarm': r.alarm,
        });
      case SyncTable.subscriptions:
        json.addAll({
          'name': r.name,
          'category': r.category,
          'billing_cycle': r.billingCycle,
          'price': r.price,
          'currency': r.currency,
          'next_billing_date': _date(r.nextBillingDate),
          'payment': r.payment,
          'account': r.account,
          'auto_renew': r.autoRenew,
          'note': r.note,
          'status': r.status,
          'icon': r.icon,
          'reminder_days': r.reminderDays,
          'last_billed_date': _date(r.lastBilledDate),
        });
    }
    return json;
  }

  SyncProject _fromJson(SyncTable table, Map<String, dynamic> j) => SyncProject(
    id: j['id']! as String,
    userId: j['user_id']! as String,
    name: j['name'] as String?,
    color: j['color'] as String?,
    projectId: j['project_id'] as String?,
    title: j['title'] as String?,
    done: j['done'] as bool?,
    startDate: _parseDate(j['start_date']),
    endDate: _parseDate(j['end_date']),
    detail: j['detail'] as String?,
    note: j['note'] as String?,
    eventDate: _parseDate(j['event_date']),
    startTime: _parseTime(j['start_time']),
    endTime: _parseTime(j['end_time']),
    kind: j['kind'] as String?,
    meetingLink: j['meeting_link'] as String?,
    travelMinutes: j['travel_minutes'] as int?,
    reminderMinutes: j['reminder_minutes'] as int?,
    alarm: j['alarm'] as bool?,
    category: j['category'] as String?,
    billingCycle: j['billing_cycle'] as String?,
    price: (j['price'] as num?)?.toDouble(),
    currency: j['currency'] as String?,
    nextBillingDate: _parseDate(j['next_billing_date']),
    payment: j['payment'] as String?,
    account: j['account'] as String?,
    autoRenew: j['auto_renew'] as bool?,
    status: j['status'] as String?,
    icon: j['icon'] as String?,
    reminderDays: j['reminder_days'] as int?,
    lastBilledDate: _parseDate(j['last_billed_date']),
    createdAt: DateTime.parse(j['created_at']! as String).toUtc(),
    updatedAt: DateTime.parse(j['updated_at']! as String).toUtc(),
    deletedAt: _parseTimestamp(j['deleted_at']),
    serverUpdatedAt: _parseTimestamp(j['server_updated_at']),
  );

  String? _date(DateTime? v) {
    if (v == null) return null;
    return '${v.year.toString().padLeft(4, '0')}-'
        '${v.month.toString().padLeft(2, '0')}-'
        '${v.day.toString().padLeft(2, '0')}';
  }

  DateTime? _parseDate(Object? v) =>
      v == null ? null : DateTime.parse(v as String);
  Duration? _parseTime(Object? v) =>
      v == null ? null : parseDayTime((v as String).substring(0, 5));
  DateTime? _parseTimestamp(Object? v) =>
      v == null ? null : DateTime.parse(v as String).toUtc();
}
