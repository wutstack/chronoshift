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
    final payload = rows.map(_toJson).toList();
    try {
      await _client.from(table.name).upsert(payload);
      return rows.map((row) => SyncPushOutcome.accepted(row.id)).toList();
    } on PostgrestException {
      final outcomes = <SyncPushOutcome>[];
      for (final row in rows) {
        try {
          await _client.from(table.name).upsert(_toJson(row));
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
    final projects = <SyncProject>[];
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
      projects.addAll(response.map(_fromJson));
      more = response.length == pageSize;
      offset += pageSize;
    }

    var nextCursor = cursor;
    for (final row in projects) {
      final stamp = row.serverUpdatedAt;
      if (stamp != null && (nextCursor == null || stamp.isAfter(nextCursor))) {
        nextCursor = stamp;
      }
    }
    return SyncPullPage(
      projects: projects,
      nextCursor: nextCursor,
      hasMore: false,
    );
  }

  Map<String, Object?> _toJson(SyncProject row) => {
    'id': row.id,
    'user_id': row.userId,
    'name': row.name,
    'color': row.color,
    'start_date': _date(row.startDate),
    'end_date': _date(row.endDate),
    'created_at': row.createdAt.toUtc().toIso8601String(),
    'updated_at': row.updatedAt.toUtc().toIso8601String(),
    'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
    'sync_pending': false,
  };

  SyncProject _fromJson(Map<String, dynamic> json) => SyncProject(
    id: json['id']! as String,
    userId: json['user_id']! as String,
    name: json['name']! as String,
    color: json['color']! as String,
    startDate: _parseDate(json['start_date']),
    endDate: _parseDate(json['end_date']),
    createdAt: DateTime.parse(json['created_at']! as String).toUtc(),
    updatedAt: DateTime.parse(json['updated_at']! as String).toUtc(),
    deletedAt: _parseTimestamp(json['deleted_at']),
    serverUpdatedAt: _parseTimestamp(json['server_updated_at']),
  );

  String? _date(DateTime? value) => value == null
      ? null
      : '${value.year.toString().padLeft(4, '0')}-'
            '${value.month.toString().padLeft(2, '0')}-'
            '${value.day.toString().padLeft(2, '0')}';

  DateTime? _parseDate(Object? value) =>
      value == null ? null : DateTime.parse(value as String);

  DateTime? _parseTimestamp(Object? value) =>
      value == null ? null : DateTime.parse(value as String).toUtc();
}
