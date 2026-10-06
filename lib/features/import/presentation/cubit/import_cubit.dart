import 'package:chronoshifts/features/import/domain/import_file_picker.dart';
import 'package:chronoshifts/features/import/domain/repositories/import_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'import_cubit.freezed.dart';

enum ImportStatus { idle, importing, success, failure }

@freezed
abstract class ImportState with _$ImportState {
  const factory ImportState({
    @Default(ImportStatus.idle) ImportStatus status,
    String? message,
  }) = _ImportState;
}

class ImportCubit extends Cubit<ImportState> {
  ImportCubit(this._repository, this._filePicker) : super(const ImportState());

  final ImportRepository _repository;
  final ImportFilePicker _filePicker;

  Future<void> import() async {
    if (state.status == ImportStatus.importing) return;

    final previous = state;
    emit(const ImportState(status: ImportStatus.importing));
    try {
      final json = await _filePicker.pickJson();
      if (json == null) {
        emit(previous);
        return;
      }

      final result = await _repository.importJson(json);
      emit(
        ImportState(
          status: ImportStatus.success,
          message:
              'นำเข้าข้อมูลแล้ว: เพิ่ม ${result.added} · '
              'แก้ไข ${result.updated} · ข้าม ${result.skipped}',
        ),
      );
    } on Object {
      emit(
        const ImportState(
          status: ImportStatus.failure,
          message: 'นำเข้าข้อมูลไม่สำเร็จ ไฟล์ไม่ถูกต้องหรือไม่รองรับ',
        ),
      );
    }
  }
}
