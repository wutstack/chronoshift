import 'package:flutter/widgets.dart';

/// ความกว้างของข้อความบรรทัดเดียว ณ ขนาดตัวอักษรปัจจุบัน
///
/// ภาษาไทยไม่มีช่องว่างคั่นคำ พอตัดบรรทัดในช่องแคบ คำทับศัพท์อย่าง "โปรเจกต์"
/// จะหักกลางคำ จอจึงต้องรู้ก่อนว่าพอไหมแล้วจัดวางใหม่ ไม่ใช่ปล่อยให้ตัดเอง
double singleLineWidth(BuildContext context, String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}
