import 'package:chronoshifts/features/sync/data/project_sync_service.dart';
import 'package:chronoshifts/features/sync/data/sync_diagnostics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum SyncStatus { idle, syncing, failed }

class SyncState {
  const SyncState({
    this.status = SyncStatus.idle,
    this.lastSuccessAt,
    this.rejected = 0,
  });

  final SyncStatus status;
  final DateTime? lastSuccessAt;
  final int rejected;
}

class SyncCubit extends Cubit<SyncState> {
  SyncCubit(ProjectSyncService service)
    : _syncNow = service.syncNow,
      super(const SyncState());

  SyncCubit.forTest(this._syncNow) : super(const SyncState());

  final Future<ProjectSyncResult> Function() _syncNow;
  Future<void>? _running;

  Future<void> syncNow() async {
    if (state.status == SyncStatus.syncing) return;
    final run = _run();
    _running = run;
    try {
      await run;
    } finally {
      if (identical(_running, run)) _running = null;
    }
  }

  /// รอให้ซิงก์รอบที่กำลังวิ่งจบ ไม่มีรอบไหนวิ่งอยู่ก็คืนทันที
  ///
  /// ผู้เรียกต้องกันไม่ให้รอบใหม่เริ่มเอง เช่นลบบัญชีปิด auto-sync ก่อนรอ
  Future<void> whenIdle() async {
    // รอบที่จบอาจมีรอบตามหลังที่ถูกสั่งไว้ระหว่างนั้น
    while (_running != null) {
      await _running;
    }
  }

  Future<void> _run() async {
    emit(
      SyncState(status: SyncStatus.syncing, lastSuccessAt: state.lastSuccessAt),
    );
    try {
      final result = await _syncNow();
      emit(
        SyncState(
          lastSuccessAt: DateTime.now().toUtc(),
          rejected: result.rejected,
        ),
      );
    } on Object catch (error) {
      logSyncFailure('syncNow', error);
      emit(
        SyncState(
          status: SyncStatus.failed,
          lastSuccessAt: state.lastSuccessAt,
          rejected: state.rejected,
        ),
      );
    }
  }
}
