import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:chronoshifts/features/time/domain/event_reminder_rules.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'event.freezed.dart';

/// ประเภทของนัดหมาย
///
/// ชื่อค่าถูกเก็บลงฐานข้อมูลตรง ๆ (`online` / `onsite`) ให้ตรงกับ CHECK ของ
/// `supabase/migrations/` — เปลี่ยนชื่อค่าคือการ migrate ข้อมูล ไม่ใช่ rename
enum EventKind {
  online('ออนไลน์'),
  onsite('ออนไซต์');

  const EventKind(this.label);

  /// คำที่ผู้ใช้เห็น ตาม glossary ใน CONTEXT.md
  final String label;
}

/// นัดหมายหนึ่งนัด — ผูกกับวันเดียวและเวลาเริ่ม–จบในวันนั้น
///
/// ต่างจากงานที่กินหลายวัน นัดหมายอยู่ในวันเดียวเสมอ นัดข้ามเที่ยงคืนจึงเป็น
/// สองนัด ซึ่งตรงกับ CHECK `end_time >= start_time` ของ schema
@freezed
abstract class Event with _$Event {
  const factory Event({
    required String id,
    required String title,

    /// วันของนัด (ตัดเวลาออกแล้ว)
    required DateTime date,

    /// ระยะจากเที่ยงคืนถึงเวลาเริ่ม
    required Duration start,

    /// ระยะจากเที่ยงคืนถึงเวลาจบ — บังคับมีค่าใน v1 เพราะการตรวจนัดชนใน
    /// ticket 09 ต้องใช้ ต่างจาก schema ฝั่ง Supabase ที่ยอมให้เป็น null
    required Duration end,
    required EventKind kind,
    required DateTime createdAt,
    required DateTime updatedAt,

    /// `null` = ไม่ได้สังกัดโปรเจกต์ไหน แสดงเป็น "กล่องเข้า"
    ///
    /// เป็น null ได้สามทาง: ผู้ใช้เลือกกล่องเข้าเอง ยังไม่มีโปรเจกต์ให้เลือก
    /// เลยตอนสร้าง หรือโปรเจกต์ที่สังกัดถูกลบ (`ON DELETE SET NULL`)
    String? projectId,
    @Default('') String meetingLink,

    /// เวลาเดินทางของนัดออนไซต์ (นาที) — ticket 09 เอาไปใช้จริง
    @Default(defaultTravelMinutes) int travelMinutes,

    /// เตือนก่อนเริ่มกี่นาที (1–1440) `null` = ไม่เตือน ดู
    /// `assertValidReminderMinutes` นัดออนไซต์ที่เผื่อเวลาเดินทางนับจากเวลา
    /// ออกเดินทาง
    @Default(defaultEventReminderMinutes) int? reminderMinutes,

    /// ปลุกแบบนาฬิกา (เต็มจอ เสียงดังจนกว่าจะกดหยุด) แทนแจ้งเตือนธรรมดา
    @Default(false) bool alarm,
  }) = _Event;
}

extension EventX on Event {
  /// ลิงก์ที่กดเข้าประชุมได้จริง คืน `null` ถ้าใช้ไม่ได้
  Uri? get meetingUri =>
      kind == EventKind.online ? parseMeetingLink(meetingLink) : null;
}

/// แปลงข้อความเป็นลิงก์ที่เปิดได้ คืน `null` ถ้าใช้ไม่ได้
///
/// ผู้ใช้พิมพ์ช่องนี้เอง จะได้ทั้งค่าว่างและข้อความที่ไม่ใช่ลิงก์ — กรอง
/// ที่นี่ที่เดียว ปุ่ม "เข้าประชุม" จึงไม่โผล่มาให้กดแล้วเงียบ
///
/// เกณฑ์คือ "มีชื่อโฮสต์" ไม่ใช่ "เป็น http(s)" เพราะลิงก์เข้าประชุมของจริง
/// จำนวนมากเป็น deep link ของแอป (`zoommtg://`, `msteams://`) ซึ่งเป็นวิธี
/// เปิดแอปประชุมโดยตรง ส่วน `javascript:` `file:` `data:` ตกไปเองเพราะ
/// ไม่มีโฮสต์ ไม่ต้องมีบัญชีดำให้ตามอัปเดต
Uri? parseMeetingLink(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return null;

  // คนวางลิงก์มาแบบไม่มี scheme บ่อยมาก (`meet.google.com/abc-def`)
  // เติม https ให้แทนที่จะเงียบ ๆ ไม่ขึ้นปุ่มให้
  final uri = Uri.tryParse(text.contains('://') ? text : 'https://$text');
  if (uri == null) return null;

  // ต้องมีจุดคั่นโดเมนจริง ๆ — ไม่งั้นข้อความอย่าง "ห้องประชุมชั้น 3" ที่ถูก
  // เติม https:// เข้าไปจะกลายเป็น "โฮสต์" ที่กดแล้วเปิดอะไรไม่ได้
  return uri.host.contains('.') ? uri : null;
}
