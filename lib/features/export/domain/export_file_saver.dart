enum ExportSaveResult { saved, cancelled }

// A named seam keeps platform file picking out of presentation tests.
// ignore: one_member_abstracts
abstract interface class ExportFileSaver {
  Future<ExportSaveResult> saveJson({
    required String fileName,
    required String contents,
  });
}
