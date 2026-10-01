import 'package:chronoshifts/features/export/domain/export_file_saver.dart';
import 'package:chronoshifts/features/export/domain/repositories/export_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum ExportStatus { idle, exporting, success, failure }

class ExportState {
  const ExportState({
    this.status = ExportStatus.idle,
    this.message,
  });

  final ExportStatus status;
  final String? message;
}

class ExportCubit extends Cubit<ExportState> {
  ExportCubit(this._repository, this._fileSaver) : super(const ExportState());

  final ExportRepository _repository;
  final ExportFileSaver _fileSaver;

  Future<void> export() async {
    if (state.status == ExportStatus.exporting) return;

    emit(const ExportState(status: ExportStatus.exporting));
    try {
      final json = await _repository.exportJson();
      final result = await _fileSaver.saveJson(
        fileName: 'chronoshifts-export.json',
        contents: json,
      );
      switch (result) {
        case ExportSaveResult.saved:
          emit(
            const ExportState(
              status: ExportStatus.success,
              message: 'ส่งออกข้อมูลแล้ว',
            ),
          );
        case ExportSaveResult.cancelled:
          emit(const ExportState());
      }
    } on Object {
      emit(
        const ExportState(
          status: ExportStatus.failure,
          message: 'ส่งออกข้อมูลไม่สำเร็จ กรุณาลองใหม่',
        ),
      );
    }
  }
}
