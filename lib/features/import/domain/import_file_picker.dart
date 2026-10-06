// Import file IO stays behind a seam so picker cancellation is testable.
// ignore: one_member_abstracts
abstract interface class ImportFilePicker {
  /// Returns the selected JSON contents, or null when the chooser is cancelled.
  Future<String?> pickJson();
}
