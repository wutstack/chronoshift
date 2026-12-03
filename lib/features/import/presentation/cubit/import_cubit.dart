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

  /// คืนผลสุดท้ายด้วย เพราะถ้าแผงถูกปิดไปก่อนจะไม่มีใครฟัง state
  /// ผู้ใช้ยกเลิกการเลือกไฟล์ = ไม่มีข้อความให้แจ้ง
  Future<ImportState> import() async {
    if (state.status == ImportStatus.importing) return state;

    final previous = state;
    emit(const ImportState(status: ImportStatus.importing));
    try {
      final json = await _filePicker.pickJson();
      if (json == null) {
        _finish(previous);
        return const ImportState();
      }

      final result = await _repository.importJson(json);
      return _finish(
        ImportState(
          status: ImportStatus.success,
          message:
              'นำเข้าข้อมูลแล้ว: เพิ่ม ${result.added} · '
              'แก้ไข ${result.updated} · ข้าม ${result.skipped}',
        ),
      );
    } on Object {
      return _finish(
        const ImportState(
          status: ImportStatus.failure,
          message: 'นำเข้าข้อมูลไม่สำเร็จ ไฟล์ไม่ถูกต้องหรือไม่รองรับ',
        ),
      );
    }
  }

  /// ผู้ใช้ปิดแผงตั้งค่าระหว่างรอได้ cubit ถูกปิดไปแล้วจึงไม่มีใครรอฟังผล
  ImportState _finish(ImportState result) {
    if (!isClosed) emit(result);
    return result;
  }
}
