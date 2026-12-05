import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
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

/// ปุ่ม "เข้าประชุม" ของนัดออนไลน์ที่มีลิงก์ใช้ได้
class JoinMeetingButton extends StatelessWidget {
  const JoinMeetingButton({
    required this.onTap,
    this.background,
    this.foreground,
    super.key,
  });

  final VoidCallback onTap;

  /// พื้นของปุ่ม ไม่ส่ง = น้ำเงินเข้มของ Time
  ///
  /// การ์ดนัดถัดไปของ Today เป็นพื้นน้ำเงินอยู่แล้ว ปุ่มสีเดียวกันจะกลืนไป
  final Color? background;

  /// สีตัวอักษรและไอคอน ต้องผ่าน 4.5:1 บน [background]
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fg = foreground ?? t.inkOnAccent;

    return Semantics(
      button: true,
      label: 'เข้าประชุม',
      child: GestureDetector(
        // แตะปุ่มนี้ต้องไม่เปิดฟอร์มแก้ไขข้างหลังไปด้วย — GestureDetector
        // ตัวในชนะการชิงท่าทางอยู่แล้ว แต่ต้องเป็น opaque ไม่ใช่ปล่อยผ่าน
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: MinTapTarget(
          child: ExcludeSemantics(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: background ?? timeAccent.deep,
                borderRadius: BorderRadius.circular(radiusStatusChip),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.videocam_rounded, size: 13, color: fg),
                  const SizedBox(width: 5),
                  Text(
                    'เข้าประชุม',
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall!.copyWith(color: fg),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
