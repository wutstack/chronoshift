import 'package:flutter/widgets.dart';

/// ความกว้างของข้อความบรรทัดเดียว ณ ขนาดตัวอักษรปัจจุบัน
///
/// ภาษาไทยไม่มีช่องว่างคั่นคำ พอตัดบรรทัดในช่องแคบ คำทับศัพท์อย่าง "โปรเจกต์"
/// จะหักกลางคำ จอจึงต้องรู้ก่อนว่าพอไหมแล้วจัดวางใหม่ ไม่ใช่ปล่อยให้ตัดเอง
///
/// [maxScaleFactor] ใช้กับข้อความที่ถูกห่อด้วย
/// `MediaQuery.withClampedTextScaling` ค่าที่วัดจะได้ตรงกับที่วาดจริง
double singleLineWidth(
  BuildContext context,
  String text,
  TextStyle style, {
  double maxScaleFactor = double.infinity,
}) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: maxScaleFactor),
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

/// ความสูงของข้อความหนึ่งบรรทัด ณ ขนาดตัวอักษรปัจจุบัน
double singleLineHeight(BuildContext context, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: 'ก', style: style),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final height = painter.height;
  painter.dispose();
  return height;
}

/// ขนาดตัวอักษรของเนื้อหาที่ใช้เป็นตัวแทนอัตราขยายของทั้งจอ
const _bodyFontSize = 14.0;

/// ความยาวที่ขยายตามตัวอักษรของเนื้อหา ใช้เป็นเกณฑ์ว่า "จอกว้างพอไหม"
///
/// ห้ามใช้ `TextScaler.scale(ความยาว)` แทน — Android 14 ขึ้นไปขยายตัวอักษร
/// แบบไม่เป็นเส้นตรง ขนาดใหญ่ขยายน้อยกว่าขนาดเล็ก `scale(390)` จึงถูกอ่านเป็น
/// ตัวอักษรขนาด 390 ซึ่งแทบไม่ขยาย ทั้งที่ข้อความบนจอขยายเกือบเต็มอัตรา
/// เกณฑ์จึงไม่เคยถูกข้าม ตัวอักษรขยายแบบเส้นตรงได้ค่าเท่าเดิม
/// (docs/troubleshooting/nonlinear-font-scale-layout-thresholds.md)
double scaledLength(BuildContext context, double length) =>
    textScaleOf(MediaQuery.textScalerOf(context)) * length;

/// อัตราขยายของ [scaler] ที่ขนาดตัวอักษรของเนื้อหา
double textScaleOf(TextScaler scaler) =>
    scaler.scale(_bodyFontSize) / _bodyFontSize;
