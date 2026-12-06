import 'dart:convert';

import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:freezed_annotation/freezed_annotation.dart' show immutable;

/// เรื่องที่เตือน — ticket 01 มีแค่นัดหมาย สรุปงานและตัดเงินมาใน ticket 06/07
enum ReminderKind { event }

/// ที่ที่แอปพาไปเมื่อผู้ใช้แตะแจ้งเตือน
///
/// เก็บเป็นข้อความใน payload ของแจ้งเตือน ซึ่งรอดข้ามการปิดแอปและรีบูต
/// จึงต้องแปลงไปกลับได้ และอ่านข้อความที่ไม่รู้จักแล้วคืน `null` ไม่ล้ม
/// (แจ้งเตือนที่แอปรุ่นใหม่กว่าตั้งไว้ แล้วผู้ใช้ย้อนกลับมารุ่นนี้)
sealed class ReminderTarget {
  const ReminderTarget();

  /// ข้อความที่เก็บใน payload
  String encode();

  /// อ่าน payload กลับเป็นปลายทาง คืน `null` เมื่ออ่านไม่ออก
  static ReminderTarget? decode(String? payload) {
    if (payload == null) return null;
    const agenda = AgendaTarget._prefix;
    if (payload.startsWith(agenda)) {
      return AgendaTarget._decode(payload.substring(agenda.length));
    }
    return null;
  }
}

/// มุมมอง "นัดหมาย" ของวัน [date] ใน Time
@immutable
final class AgendaTarget extends ReminderTarget {
  AgendaTarget(DateTime date) : date = dateOnly(date);

  static const _prefix = 'agenda:';

  final DateTime date;

  static AgendaTarget? _decode(String value) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
    if (match == null) return null;
    final year = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    final date = DateTime(year, month, day);
    // DateTime ยอมรับ 2026-02-31 แล้วเลื่อนเป็นเดือนถัดไปเงียบ ๆ
    if (date.year != year || date.month != month || date.day != day) {
      return null;
    }
    return AgendaTarget(date);
  }

  @override
  String encode() {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$_prefix${date.year}-$month-$day';
  }

  @override
  bool operator ==(Object other) => other is AgendaTarget && other.date == date;

  @override
  int get hashCode => Object.hash(AgendaTarget, date);

  @override
  String toString() => 'AgendaTarget(${encode()})';
}

/// การเตือนหนึ่งครั้งที่คำนวณจากข้อมูล ไม่ใช่ข้อมูลที่ผู้ใช้สร้างเอง (ADR-0010)
@immutable
final class Reminder {
  const Reminder({
    required this.key,
    required this.kind,
    required this.fireAt,
    required this.title,
    required this.body,
    required this.target,
  });

  /// ชื่อที่คงที่ของการเตือนนี้ เช่น `event:{id}` — ใช้ทำ [id]
  final String key;

  final ReminderKind kind;

  /// เวลาที่เตือน ตามนาฬิกาของเครื่อง
  final DateTime fireAt;

  final String title;

  /// เนื้อหา อาจมีหลายบรรทัด
  final String body;

  /// ที่ที่แอปพาไปเมื่อแตะแจ้งเตือน
  final ReminderTarget target;

  /// id ของแจ้งเตือนในเครื่อง ดู [reminderId]
  int get id => reminderId(key);

  @override
  bool operator ==(Object other) =>
      other is Reminder &&
      other.key == key &&
      other.kind == kind &&
      other.fireAt == fireAt &&
      other.title == title &&
      other.body == body &&
      other.target == target;

  @override
  int get hashCode => Object.hash(key, kind, fireAt, title, body, target);

  @override
  String toString() => 'Reminder($key @ $fireAt: $title)';
}

/// id ของแจ้งเตือนจาก [key]
///
/// ต้องคงที่ข้ามการเปิดแอป จัดคิวใหม่แล้วจะได้ทับตัวเดิมแทนที่จะซ้อนกัน
/// `String.hashCode` ไม่รับประกันข้อนี้ จึงใช้ FNV-1a 32 บิต แล้วตัดเหลือ
/// 31 บิต เพราะ Android รับ id เป็น int 32 บิตแบบมีเครื่องหมาย
int reminderId(String key) {
  var hash = 0x811c9dc5;
  for (final unit in utf8.encode(key)) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}
