import 'package:chronoshifts/app.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ชื่อเดือนและชื่อวันภาษาไทยของ intl ต้องโหลดก่อน ไม่งั้น DateFormat ที่ใช้
  // locale th จะโยน error ตอนฟอร์แมตครั้งแรก
  await initializeDateFormatting('th');

  configureDependencies();

  runApp(const ChronoShiftApp());
}
