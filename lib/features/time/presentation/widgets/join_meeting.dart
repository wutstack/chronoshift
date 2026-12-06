import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// เปิดลิงก์ประชุมนอกแอปให้แอปประชุมจับ ไม่ใช่เปิด webview ในแอป
///
/// อยู่ที่เดียวเพราะทั้งมุมมองนัดหมายของ Time และการ์ดนัดถัดไปของ Today
/// มีปุ่มเข้าประชุม เปิดไม่ได้ต้องบอกผู้ใช้เหมือนกันทั้งสองที่
Future<void> joinMeeting(BuildContext context, Uri uri) async {
  final messenger = ScaffoldMessenger.of(context);
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on Object {
    // บางแพลตฟอร์มโยนแทนการคืน false เมื่อไม่มีแอปรับลิงก์
    // ผลต่อผู้ใช้เหมือนกัน
  }
  if (opened || !context.mounted) return;

  showAppMessage(messenger, 'เปิดลิงก์ประชุมไม่ได้');
}

/// คำบนปุ่มเข้าประชุม ใช้คำเดียวกันทุกที่ที่มีปุ่มนี้
const joinMeetingLabel = 'เข้าประชุม';
