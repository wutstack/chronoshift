import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';

/// แปลงหมวดหมู่ในชั้น domain เป็นสีที่ใช้วาดจริง
///
/// อยู่แยกจาก [SubCategory] เพราะ domain เป็น Dart ล้วน ไม่รู้จัก `Color` —
/// สีของหมวดหมู่อยู่ที่เดียวใน `core/theme` ตามกติกาแอป ห้ามกระจายไปวิดเจ็ต
///
/// ชื่อค่าของ enum ตรงกับ [PaletteColor.id] ของ [subCategories] ทุกตัวอยู่แล้ว
/// (`entertain`, `music`, ...) จึงเทียบด้วย `.name` ได้ตรง ๆ ไม่ต้องมี mapping
/// ซ้ำสองที่
PaletteColor categoryColorOf(SubCategory category) =>
    subCategories.firstWhere((c) => c.id == category.name);
