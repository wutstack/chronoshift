// Export stays behind a repository seam so Drift is exercised independently.
// ignore: one_member_abstracts
abstract interface class ExportRepository {
  Future<String> exportJson();
}

const exportFormat = 'chronoshifts-export';
const exportVersion = 1;
