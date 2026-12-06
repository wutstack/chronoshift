import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';

/// กลุ่มบนตัวเลือกไอคอน ตามลำดับใน artboard "เลือกไอคอนบริการ"
///
/// ไม่ใช่ [SubCategory] เพราะกลุ่มกับหมวดไม่ตรงกันทุกตัว เช่น Xbox Game Pass
/// อยู่กลุ่ม "เกมและอื่น ๆ" แต่หมวดตั้งต้นคือบันเทิง
enum ServiceIconGroup {
  video('ดูหนัง / ซีรีส์'),
  music('เพลง'),
  work('AI และทำงาน'),
  cloud('คลาวด์'),
  more('เกมและอื่น ๆ');

  const ServiceIconGroup(this.label);

  final String label;
}

/// บริการที่รู้จักหนึ่งรายการ (Service icon ใน CONTEXT.md)
///
/// ไอคอนคือ [letter] สี [letterColor] บนพื้น [brandColor] ไม่ใช่โลโก้จริง
/// (ADR-0009) สีเป็นค่า ARGB 32 บิตเพราะชั้นนี้เป็น Dart ล้วน ไม่รู้จัก
/// `Color` ของ Flutter
class ServiceIcon {
  const ServiceIcon({
    required this.key,
    required this.name,
    required this.group,
    required this.category,
    required this.letter,
    required this.brandColor,
    required this.letterColor,
    this.aliases = const [],
  });

  /// ค่าที่เก็บใน `Subscription.icon` และซิงก์ขึ้น cloud — เปลี่ยน key ของ
  /// บริการเดิมคือการ migrate ข้อมูล ไม่ใช่ rename เฉย ๆ
  final String key;

  /// ชื่อที่แสดงบนตัวเลือกไอคอน
  final String name;

  /// ชื่อเรียกอื่นที่ผู้ใช้มักพิมพ์ รวมชื่อไทย ใช้จับคู่ชื่อเท่านั้น
  final List<String> aliases;

  final ServiceIconGroup group;

  /// หมวดที่ฟอร์มใส่ให้เองเมื่อชื่อตรงกับบริการนี้
  final SubCategory category;

  final String letter;

  final int brandColor;

  /// ขาวหรือเกือบดำ ตัวที่ได้ contrast กับ [brandColor] ถึง 3:1 สำหรับ
  /// ตัวอักษรใหญ่หนา
  final int letterColor;
}

const _white = 0xFFFFFFFF;

/// เท่ากับ `AppTokens.inkOnAccent` (ตัวอักษรเกือบดำบนพื้นสีสดของ Pop Bento)
const _ink = 0xFF0D0D12;

/// บริการที่รู้จักทั้งหมด เรียงตามกลุ่มและลำดับใน artboard "เลือกไอคอนบริการ"
///
/// สีและตัวอักษรตามภาพบน canvas ชื่อเรียกอื่นห้ามซ้ำกับของบริการอื่นหลัง
/// [normalizeServiceName] (มีเทสต์) ไม่งั้นชื่อเดียวจับคู่ได้สองบริการ
const serviceIconCatalog = <ServiceIcon>[
  ServiceIcon(
    key: 'netflix',
    name: 'Netflix',
    aliases: ['เน็ตฟลิกซ์', 'เน็ตฟลิก', 'เน็ทฟลิกซ์', 'เนตฟลิกซ์'],
    group: ServiceIconGroup.video,
    category: SubCategory.entertain,
    letter: 'N',
    brandColor: 0xFFE50914,
    letterColor: _white,
  ),
  ServiceIcon(
    key: 'youtube_premium',
    name: 'YouTube Premium',
    aliases: ['YouTube', 'ยูทูบ', 'ยูทูป', 'ยูทูบพรีเมียม', 'ยูทูปพรีเมียม'],
    group: ServiceIconGroup.video,
    category: SubCategory.entertain,
    letter: 'Y',
    brandColor: 0xFFFF0000,
    letterColor: _white,
  ),
  ServiceIcon(
    key: 'disney_plus_hotstar',
    name: 'Disney+ Hotstar',
    aliases: [
      'Disney+',
      'Disney Plus',
      'Disney Plus Hotstar',
      'Hotstar',
      'ดิสนีย์',
      'ดิสนีย์พลัส',
      'ดิสนีย์พลัสฮอตสตาร์',
    ],
    group: ServiceIconGroup.video,
    category: SubCategory.entertain,
    letter: 'D',
    brandColor: 0xFF113CCF,
    letterColor: _white,
  ),
  ServiceIcon(
    key: 'prime_video',
    name: 'Prime Video',
    aliases: [
      'Amazon Prime',
      'Amazon Prime Video',
      'Prime',
      'ไพรม์วิดีโอ',
      'ไพร์มวิดีโอ',
      'อเมซอนไพรม์',
    ],
    group: ServiceIconGroup.video,
    category: SubCategory.entertain,
    letter: 'P',
    brandColor: 0xFF00A8E1,
    letterColor: _ink,
  ),
  ServiceIcon(
    key: 'max',
    name: 'Max',
    aliases: ['HBO Max', 'HBO', 'HBO GO', 'เอชบีโอ', 'เอชบีโอแม็กซ์'],
    group: ServiceIconGroup.video,
    category: SubCategory.entertain,
    letter: 'M',
    brandColor: 0xFF002BE7,
    letterColor: _white,
  ),
  ServiceIcon(
    key: 'viu',
    name: 'Viu',
    aliases: ['Viu Premium'],
    group: ServiceIconGroup.video,
    category: SubCategory.entertain,
    letter: 'V',
    brandColor: 0xFFF5B70A,
    letterColor: _ink,
  ),
  ServiceIcon(
    key: 'wetv',
    name: 'WeTV',
    aliases: ['WeTV VIP', 'วีทีวี'],
    group: ServiceIconGroup.video,
    category: SubCategory.entertain,
    letter: 'W',
    brandColor: 0xFFFF6022,
    letterColor: _ink,
  ),
  ServiceIcon(
    key: 'iqiyi',
    name: 'iQIYI',
    aliases: ['iQIYI VIP', 'อ้ายฉีอี้'],
    group: ServiceIconGroup.video,
    category: SubCategory.entertain,
    letter: 'i',
    brandColor: 0xFF00CC36,
    letterColor: _ink,
  ),
  ServiceIcon(
    key: 'spotify',
    name: 'Spotify',
    aliases: ['Spotify Premium', 'สปอติฟาย', 'สปอทิฟาย', 'สปอติฟายพรีเมียม'],
    group: ServiceIconGroup.music,
    category: SubCategory.music,
    letter: 'S',
    brandColor: 0xFF1DB954,
    letterColor: _ink,
  ),
  ServiceIcon(
    key: 'apple_music',
    name: 'Apple Music',
    aliases: [
      'แอปเปิลมิวสิก',
      'แอปเปิลมิวสิค',
      'แอปเปิ้ลมิวสิก',
      'แอปเปิ้ลมิวสิค',
    ],
    group: ServiceIconGroup.music,
    category: SubCategory.music,
    letter: 'A',
    brandColor: 0xFFFA243C,
    letterColor: _white,
  ),
  ServiceIcon(
    key: 'youtube_music',
    name: 'YouTube Music',
    aliases: ['YT Music', 'ยูทูบมิวสิก', 'ยูทูบมิวสิค'],
    group: ServiceIconGroup.music,
    category: SubCategory.music,
    letter: 'Y',
    brandColor: 0xFFFF0000,
    letterColor: _white,
  ),
  ServiceIcon(
    key: 'joox',
    name: 'JOOX',
    aliases: ['JOOX VIP', 'จูกซ์'],
    group: ServiceIconGroup.music,
    category: SubCategory.music,
    letter: 'J',
    brandColor: 0xFF00C96A,
    letterColor: _ink,
  ),
  ServiceIcon(
    key: 'chatgpt_plus',
    name: 'ChatGPT Plus',
    aliases: ['ChatGPT', 'ChatGPT Pro', 'OpenAI', 'แชทจีพีที'],
    group: ServiceIconGroup.work,
    category: SubCategory.work,
    letter: 'C',
    brandColor: 0xFF10A37F,
    letterColor: _white,
  ),
  ServiceIcon(
    key: 'gemini',
    name: 'Gemini',
    aliases: ['Gemini Advanced', 'Google Gemini', 'Google AI Pro', 'เจมิไน'],
    group: ServiceIconGroup.work,
    category: SubCategory.work,
    letter: 'G',
    brandColor: 0xFF4285F4,
    letterColor: _white,
  ),
  ServiceIcon(
    key: 'canva_pro',
    name: 'Canva Pro',
    aliases: ['Canva', 'แคนวา'],
    group: ServiceIconGroup.work,
    category: SubCategory.work,
    letter: 'C',
    brandColor: 0xFF00C4CC,
    letterColor: _ink,
  ),
  ServiceIcon(
    key: 'notion',
    name: 'Notion',
    aliases: ['Notion Plus', 'โนชั่น'],
    group: ServiceIconGroup.work,
    category: SubCategory.work,
    letter: 'N',
    brandColor: 0xFFFFFFFF,
    letterColor: _ink,
  ),
  ServiceIcon(
    key: 'microsoft_365',
    name: 'Microsoft 365',
    aliases: [
      'Office 365',
      'Microsoft Office',
      'MS Office',
      'Office',
      'ไมโครซอฟท์ 365',
      'ออฟฟิศ 365',
    ],
    group: ServiceIconGroup.work,
    category: SubCategory.work,
    letter: 'M',
    brandColor: 0xFFD83B01,
    letterColor: _white,
  ),
  ServiceIcon(
    key: 'capcut_pro',
    name: 'CapCut Pro',
    aliases: ['CapCut', 'แคปคัต'],
    group: ServiceIconGroup.work,
    category: SubCategory.work,
    letter: 'C',
    brandColor: 0xFFF5F4FA,
    letterColor: _ink,
  ),
  ServiceIcon(
    key: 'icloud_plus',
    name: 'iCloud+',
    aliases: ['iCloud Plus', 'ไอคลาวด์'],
    group: ServiceIconGroup.cloud,
    category: SubCategory.cloud,
    letter: 'i',
    brandColor: 0xFF3693F3,
    letterColor: _white,
  ),
  ServiceIcon(
    key: 'google_one',
    name: 'Google One',
    aliases: ['กูเกิลวัน', 'กูเกิ้ลวัน'],
    group: ServiceIconGroup.cloud,
    category: SubCategory.cloud,
    letter: 'G',
    brandColor: 0xFF4285F4,
    letterColor: _white,
  ),
  ServiceIcon(
    key: 'dropbox',
    name: 'Dropbox',
    aliases: ['Dropbox Plus', 'ดรอปบ็อกซ์'],
    group: ServiceIconGroup.cloud,
    category: SubCategory.cloud,
    letter: 'D',
    brandColor: 0xFF0061FF,
    letterColor: _white,
  ),
  ServiceIcon(
    key: 'line',
    name: 'LINE',
    aliases: ['LINE Premium', 'ไลน์', 'ไลน์พรีเมียม'],
    group: ServiceIconGroup.more,
    category: SubCategory.other,
    letter: 'L',
    brandColor: 0xFF06C755,
    letterColor: _ink,
  ),
  ServiceIcon(
    key: 'duolingo',
    name: 'Duolingo',
    aliases: ['Super Duolingo', 'Duolingo Super', 'Duolingo Max', 'ดูโอลิงโก'],
    group: ServiceIconGroup.more,
    category: SubCategory.learn,
    letter: 'D',
    brandColor: 0xFF58CC02,
    letterColor: _ink,
  ),
  ServiceIcon(
    key: 'xbox_game_pass',
    name: 'Xbox Game Pass',
    aliases: ['Game Pass', 'Xbox', 'Xbox Game Pass Ultimate', 'เกมพาส'],
    group: ServiceIconGroup.more,
    category: SubCategory.entertain,
    letter: 'X',
    brandColor: 0xFF107C10,
    letterColor: _white,
  ),
  ServiceIcon(
    key: 'playstation_plus',
    name: 'PlayStation Plus',
    aliases: ['PS Plus', 'PlayStation', 'PSN', 'เพลย์สเตชัน', 'เพลย์สเตชั่น'],
    group: ServiceIconGroup.more,
    category: SubCategory.entertain,
    letter: 'P',
    brandColor: 0xFF0070D1,
    letterColor: _white,
  ),
];

/// ทำชื่อให้อยู่ในรูปที่ใช้เทียบ: ตัวพิมพ์เล็ก ไม่มีช่องว่างและเครื่องหมาย
///
/// เก็บไว้แค่ตัวอักษร (รวมสระและวรรณยุกต์ไทยซึ่งเป็น combining mark) กับตัวเลข
/// "Disney+ Hotstar", "disney hotstar" และ "DISNEY-HOTSTAR" จึงเป็นค่าเดียวกัน
String normalizeServiceName(String name) =>
    name.toLowerCase().replaceAll(_notLetterOrDigit, '');

final _notLetterOrDigit = RegExp(r'[^\p{L}\p{M}\p{N}]', unicode: true);

/// หาบริการจาก key ที่เก็บใน `Subscription.icon`
///
/// คืน `null` เมื่อไม่มีไอคอน หรือเป็น key ที่แอปรุ่นนี้ไม่รู้จัก (ซิงก์หรือ
/// นำเข้ามาจากแอปที่ใหม่กว่า) — จอแสดงเป็นตัวอักษรตัวแรกของชื่อแทน
ServiceIcon? serviceIconOf(String? key) => key == null ? null : _byKey[key];

/// บริการที่ชื่อตรงกับ [name] เทียบกับชื่อและชื่อเรียกอื่นหลัง
/// [normalizeServiceName] คืน `null` เมื่อไม่ตรงบริการใด
///
/// ต้องตรงทั้งคำ ไม่ใช่แค่ขึ้นต้นเหมือนกัน เพราะฟอร์มใส่ไอคอนและหมวดให้เอง
/// ระหว่างพิมพ์ "Net" ยังไม่ควรกลายเป็น Netflix
ServiceIcon? matchServiceIcon(String name) =>
    _byName[normalizeServiceName(name)];

/// บริการที่ชื่อหรือชื่อเรียกอื่นมี [query] อยู่ เรียงตาม [serviceIconCatalog]
///
/// ช่องค้นหาของตัวเลือกไอคอน ทำให้อยู่ในรูปเดียวกับ [matchServiceIcon] แต่
/// เทียบแบบ "มีอยู่ในชื่อ" เพราะคนค้นพิมพ์ทีละตัว คำค้นที่ว่าง (หรือเหลือว่าง
/// หลังตัดช่องว่างและเครื่องหมาย) ได้ทุกบริการ
List<ServiceIcon> searchServiceIcons(String query) {
  final needle = normalizeServiceName(query);
  if (needle.isEmpty) return serviceIconCatalog;
  return [
    for (final icon in serviceIconCatalog)
      if (_namesOf[icon.key]!.any((name) => name.contains(needle))) icon,
  ];
}

final Map<String, List<String>> _namesOf = {
  for (final icon in serviceIconCatalog)
    icon.key: [
      for (final name in [icon.name, ...icon.aliases])
        normalizeServiceName(name),
    ],
};

final Map<String, ServiceIcon> _byKey = {
  for (final icon in serviceIconCatalog) icon.key: icon,
};

final Map<String, ServiceIcon> _byName = {
  for (final icon in serviceIconCatalog)
    for (final name in [icon.name, ...icon.aliases])
      normalizeServiceName(name): icon,
};
