import 'package:freezed_annotation/freezed_annotation.dart';

part 'import_repository.freezed.dart';

// Import stays behind a repository seam so merge/validation use real Drift tests.
// ignore: one_member_abstracts
abstract interface class ImportRepository {
  Future<ImportResult> importJson(String json);
}

@freezed
abstract class ImportResult with _$ImportResult {
  const factory ImportResult({
    required int added,
    required int updated,
    required int skipped,
  }) = _ImportResult;
}
