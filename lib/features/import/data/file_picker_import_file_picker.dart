import 'dart:convert';

import 'package:chronoshifts/features/import/domain/import_file_picker.dart';
import 'package:file_picker/file_picker.dart';

class FilePickerImportFilePicker implements ImportFilePicker {
  const FilePickerImportFilePicker();

  @override
  Future<String?> pickJson() async {
    final file = await FilePicker.pickFile(
      dialogTitle: 'นำเข้าข้อมูล',
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (file == null) return null;

    return utf8.decode(await file.readAsBytes());
  }
}
