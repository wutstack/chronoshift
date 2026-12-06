import 'dart:async';

import 'package:freezed_annotation/freezed_annotation.dart' show immutable;

/// ชนิดของแจ้งเตือน หนึ่งชนิดคือหนึ่ง channel ของ Android ซึ่งผู้ใช้ปิดเสียง
/// ทีละชนิดได้ในตั้งค่าของระบบ (ADR-0010)
enum NotificationChannelKind { events }

/// แจ้งเตือนหนึ่งรายการที่ต้องเด้งตามเวลา
@immutable
final class ScheduledNotification {
  const ScheduledNotification({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    required this.channel,
    required this.payload,
  });

  /// id ในเครื่อง ตั้งซ้ำ id เดิมคือทับตัวเดิม
  final int id;

  /// เวลาที่เด้ง ตามนาฬิกาของเครื่อง
  final DateTime at;

  final String title;

  /// เนื้อหา อาจมีหลายบรรทัด
  final String body;

  final NotificationChannelKind channel;

  /// ข้อความที่ได้คืนเมื่อผู้ใช้แตะแจ้งเตือน
  final String payload;

  @override
  bool operator ==(Object other) =>
      other is ScheduledNotification &&
      other.id == id &&
      other.at == at &&
      other.title == title &&
      other.body == body &&
      other.channel == channel &&
      other.payload == payload;

  @override
  int get hashCode => Object.hash(id, at, title, body, channel, payload);

  @override
  String toString() => 'ScheduledNotification($id @ $at: $title)';
}

/// ทางเดียวที่แอปคุยกับระบบแจ้งเตือนของเครื่อง
///
/// ส่วนอื่นของแอปห้ามแตะ plugin ตรง ๆ (`spec/CONTEXT.md`) ทุกเมธอดต้องไม่โยน
/// ข้อผิดพลาดของเครื่องกลับมา แจ้งเตือนที่ใช้ไม่ได้ต้องไม่ทำให้แอปใช้ไม่ได้
abstract interface class NotificationGateway {
  /// เตรียมระบบแจ้งเตือน เรียกครั้งเดียวตอนเปิดแอป เรียกซ้ำได้
  Future<void> initialize();

  /// payload ของแจ้งเตือนที่ผู้ใช้แตะจนแอปเปิดขึ้นมา ไม่มีก็ `null`
  Future<String?> launchPayload();

  /// payload ของแจ้งเตือนที่ผู้ใช้แตะขณะแอปทำงานอยู่
  Stream<String> get taps;

  /// ให้คิวในเครื่องเหลือเท่ากับ [notifications] พอดี
  ///
  /// ตัวที่มีอยู่แล้วแต่ไม่อยู่ในรายการถูกยกเลิก ตัวที่มี id เดิมถูกทับ
  Future<void> replaceAll(List<ScheduledNotification> notifications);

  /// ขอสิทธิ์แจ้งเตือนด้วยกล่องของระบบ คืน `true` เมื่อได้สิทธิ์
  Future<bool> requestNotificationsPermission();

  Future<void> close();
}

/// ใช้บนแพลตฟอร์มที่ยังไม่รองรับแจ้งเตือน (ทุกอย่างนอกจาก Android — ADR-0010)
///
/// ไม่ใช่ `final` เพื่อให้เทสต์สืบทอดแล้วแทนเฉพาะเมธอดที่สนใจได้
class NoopNotificationGateway implements NotificationGateway {
  const NoopNotificationGateway();

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> launchPayload() async => null;

  @override
  Stream<String> get taps => const Stream.empty();

  @override
  Future<void> replaceAll(List<ScheduledNotification> notifications) async {}

  @override
  Future<bool> requestNotificationsPermission() async => false;

  @override
  Future<void> close() async {}
}
