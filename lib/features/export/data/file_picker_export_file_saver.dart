import 'dart:convert';
import 'dart:typed_data';

import 'package:chronoshifts/features/export/domain/export_file_saver.dart';
import 'package:file_picker/file_picker.dart';

class FilePickerExportFileSaver implements ExportFileSaver {
  const FilePickerExportFileSaver();

  @override
  Future<ExportSaveResult> saveJson({
    required String fileName,
    required String contents,
  }) async {
    final path = await FilePicker.saveFile(
      dialogTitle: 'ส่งออกข้อมูล',
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: const ['json'],
      bytes: Uint8List.fromList(utf8.encode(contents)),
    );

    return path == null ? ExportSaveResult.cancelled : ExportSaveResult.saved;
  }
}
