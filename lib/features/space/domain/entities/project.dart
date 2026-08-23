import 'package:freezed_annotation/freezed_annotation.dart';

part 'project.freezed.dart';

/// โปรเจกต์ที่ผู้ใช้สร้าง — Dart ล้วน ไม่รู้จัก drift หรือ Flutter
@freezed
abstract class Project with _$Project {
  const factory Project({
    required String id,
    required String name,

    /// id ของสีจากจานสี หรือ `#RRGGBB` ที่ผู้ใช้เลือกเอง
    required String color,
    required DateTime createdAt,
    required DateTime updatedAt,
    DateTime? startDate,
    DateTime? endDate,
  }) = _Project;
}
