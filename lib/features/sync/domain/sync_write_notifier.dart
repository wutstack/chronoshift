import 'dart:async';

/// Emits successful local application-data writes so auto-sync can debounce
/// user edits without reacting to sync's own pending-flag maintenance.
class SyncWriteNotifier {
  final _writes = StreamController<String?>.broadcast(sync: true);

  Stream<String?> get writes => _writes.stream;

  void notify(String? userId) => _writes.add(userId);

  Future<void> close() => _writes.close();
}
