import 'dart:io';

import 'package:flutter/services.dart';

/// โหลดฟอนต์จริงของแอปเข้า engine ของเทสต์
///
/// ฟอนต์ตั้งต้นของเทสต์กว้างหนึ่ง em ทุกตัว เทสต์ที่วัดความกว้างหรือการตัดคำ
/// ต้องใช้ฟอนต์จริง: Anuphan ของเนื้อหา และ Prompt ของหัวข้อกับตัวเลข
/// (`displayFontFamily` ใน `app_theme.dart`)
Future<void> loadAppFonts() async {
  await _load('Anuphan', const ['assets/fonts/Anuphan.ttf']);
  await _load('Prompt', const [
    'assets/fonts/Prompt-SemiBold.ttf',
    'assets/fonts/Prompt-Bold.ttf',
    'assets/fonts/Prompt-ExtraBold.ttf',
  ]);
}

Future<void> _load(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final bytes = File(path).readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}
