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

  Future<void> syncNow() async {
    if (state.status == SyncStatus.syncing) return;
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
