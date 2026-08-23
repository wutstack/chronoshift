import 'package:freezed_annotation/freezed_annotation.dart';

part 'task.freezed.dart';

/// งานหนึ่งชิ้น — Dart ล้วน ไม่รู้จัก drift หรือ Flutter
@freezed
abstract class Task with _$Task {
  const factory Task({
    required String id,
    required String title,
    required bool done,
    required DateTime createdAt,
    required DateTime updatedAt,

    /// `null` = อยู่ในกล่องเข้า ไม่ได้สังกัดโปรเจกต์ไหน
    String? projectId,
    DateTime? startDate,
    DateTime? endDate,
    @Default('') String detail,
    @Default('') String note,
  }) = _Task;
}
