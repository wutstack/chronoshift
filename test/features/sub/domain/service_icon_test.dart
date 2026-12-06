import 'dart:ui';

import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/service_icon.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('serviceIconCatalog', () {
    test('มี 25 บริการตามลำดับและกลุ่มใน artboard "เลือกไอคอนบริการ"', () {
      final byGroup = {
        for (final group in ServiceIconGroup.values)
          group.label: [
            for (final icon in serviceIconCatalog)
              if (icon.group == group) icon.name,
          ],
      };

      expect(byGroup, {
        'ดูหนัง / ซีรีส์': [
          'Netflix',
          'YouTube Premium',
          'Disney+ Hotstar',
          'Prime Video',
          'Max',
          'Viu',
          'WeTV',
          'iQIYI',
        ],
        'เพลง': ['Spotify', 'Apple Music', 'YouTube Music', 'JOOX'],
        'AI และทำงาน': [
          'ChatGPT Plus',
          'Gemini',
          'Canva Pro',
          'Notion',
          'Microsoft 365',
          'CapCut Pro',
        ],
        'คลาวด์': ['iCloud+', 'Google One', 'Dropbox'],
        'เกมและอื่น ๆ': [
          'LINE',
          'Duolingo',
          'Xbox Game Pass',
          'PlayStation Plus',
        ],
      });
      expect(serviceIconCatalog, hasLength(25));
      final groupOrder = serviceIconCatalog
          .map((icon) => icon.group.index)
          .toList();
      expect(
        groupOrder,
        orderedEquals([...groupOrder]..sort()),
        reason: 'รายการเรียงตามกลุ่ม ตัวเลือกไอคอนจึงวนตามลำดับได้ตรง ๆ',
      );
    });

    test('key ไม่ซ้ำ และเป็นตัวพิมพ์เล็กกับขีดล่าง', () {
      final keys = serviceIconCatalog.map((icon) => icon.key).toList();

      expect(keys.toSet(), hasLength(keys.length));
      for (final key in keys) {
        expect(key, matches(RegExp(r'^[a-z0-9]+(?:_[a-z0-9]+)*$')));
      }
    });

    test('ชื่อและชื่อเรียกอื่นไม่ชนกันเลยหลังทำให้อยู่ในรูปที่ใช้เทียบ', () {
      final owners = <String, List<String>>{};
      for (final icon in serviceIconCatalog) {
        for (final name in [icon.name, ...icon.aliases]) {
          owners
              .putIfAbsent(normalizeServiceName(name), () => [])
              .add('${icon.key}: $name');
        }
      }

      final collisions = {
        for (final entry in owners.entries)
          if (entry.value.length > 1) entry.key: entry.value,
      };
      expect(collisions, isEmpty);
      expect(owners.keys, isNot(contains('')));
    });

    test('ตัวอักษรเป็นตัวเดียว สีตัวอักษรเป็นขาวหรือเกือบดำ', () {
      for (final icon in serviceIconCatalog) {
        expect(icon.letter.runes, hasLength(1), reason: icon.name);
        expect(
          icon.letterColor,
          anyOf(0xFFFFFFFF, 0xFF0D0D12),
          reason: icon.name,
        );
        expect(icon.brandColor >> 24, 0xFF, reason: '${icon.name} ต้องทึบ');
      }
    });

    test('ตัวอักษรบนสีแบรนด์ผ่าน 3:1 (ตัวอักษรใหญ่หนา)', () {
      final failing = <String, double>{};
      for (final icon in serviceIconCatalog) {
        final ratio = contrastRatio(
          Color(icon.letterColor),
          Color(icon.brandColor),
        );
        if (ratio < 3) failing[icon.name] = ratio;
      }

      expect(failing, isEmpty);
    });

    test('ตัวอักษรเกือบดำของ catalog เท่ากับ inkOnAccent ของธีม', () {
      // ตัวอักษรเข้มบนไอคอนต้องเป็นสีเดียวกับตัวอักษรบนพื้นสีสดทั้งแอป
      // ทั้งสองธีมใช้ค่าคงที่เดียวกัน
      expect(
        serviceIconCatalog
            .map((icon) => icon.letterColor)
            .where((color) => color != 0xFFFFFFFF)
            .toSet(),
        {0xFF0D0D12},
      );
    });

    test('หมวดตั้งต้นตามชนิดบริการ', () {
      SubCategory categoryOf(String key) => serviceIconOf(key)!.category;

      expect(categoryOf('netflix'), SubCategory.entertain);
      expect(categoryOf('xbox_game_pass'), SubCategory.entertain);
      expect(categoryOf('spotify'), SubCategory.music);
      expect(categoryOf('chatgpt_plus'), SubCategory.work);
      expect(categoryOf('icloud_plus'), SubCategory.cloud);
      expect(categoryOf('duolingo'), SubCategory.learn);
      expect(categoryOf('line'), SubCategory.other);
      for (final icon in serviceIconCatalog) {
        if (icon.group == ServiceIconGroup.music) {
          expect(icon.category, SubCategory.music, reason: icon.name);
        }
        if (icon.group == ServiceIconGroup.cloud) {
          expect(icon.category, SubCategory.cloud, reason: icon.name);
        }
      }
    });
  });

  group('serviceIconOf', () {
    test('หาบริการจาก key ได้ทุกตัว', () {
      for (final icon in serviceIconCatalog) {
        expect(serviceIconOf(icon.key), same(icon));
      }
    });

    test('ไม่มีไอคอน (null) ได้ null', () {
      expect(serviceIconOf(null), isNull);
    });

    test('key ที่ไม่รู้จักได้ null แบบไม่ล้ม', () {
      expect(serviceIconOf('service-from-a-newer-app'), isNull);
      expect(serviceIconOf(''), isNull);
      expect(serviceIconOf('Netflix'), isNull, reason: 'key ไม่ใช่ชื่อ');
    });
  });

  group('matchServiceIcon', () {
    String? keyOf(String name) => matchServiceIcon(name)?.key;

    test('ตรงกับชื่อทุกบริการ', () {
      for (final icon in serviceIconCatalog) {
        expect(matchServiceIcon(icon.name), same(icon), reason: icon.name);
      }
    });

    test('ไม่สนตัวพิมพ์', () {
      expect(keyOf('NETFLIX'), 'netflix');
      expect(keyOf('netflix'), 'netflix');
      expect(keyOf('iqiyi'), 'iqiyi');
      expect(keyOf('Joox'), 'joox');
    });

    test('ไม่สนช่องว่างทั้งหัวท้ายและระหว่างคำ', () {
      expect(keyOf('  Netflix  '), 'netflix');
      expect(keyOf('YouTubePremium'), 'youtube_premium');
      expect(keyOf('you tube   premium'), 'youtube_premium');
      expect(keyOf('Microsoft365'), 'microsoft_365');
    });

    test('ไม่สนเครื่องหมาย', () {
      expect(keyOf('Disney Hotstar'), 'disney_plus_hotstar');
      expect(keyOf('disney-hotstar'), 'disney_plus_hotstar');
      expect(keyOf('iCloud'), 'icloud_plus');
      expect(keyOf('i.Cloud+'), 'icloud_plus');
      expect(keyOf('ChatGPT-Plus!'), 'chatgpt_plus');
      expect(keyOf('LINE.'), 'line');
    });

    test('ตรงกับชื่อเรียกอื่น', () {
      expect(keyOf('Disney+'), 'disney_plus_hotstar');
      expect(keyOf('HBO Max'), 'max');
      expect(keyOf('Office 365'), 'microsoft_365');
      expect(keyOf('ChatGPT'), 'chatgpt_plus');
      expect(keyOf('PS Plus'), 'playstation_plus');
      expect(keyOf('Super Duolingo'), 'duolingo');
    });

    test('ตรงกับชื่อไทยที่ใช้บ่อย สระและวรรณยุกต์ไม่ถูกตัดทิ้ง', () {
      expect(keyOf('เน็ตฟลิกซ์'), 'netflix');
      expect(keyOf('เน็ตฟลิกซ์ '), 'netflix');
      expect(keyOf('สปอติฟาย'), 'spotify');
      expect(keyOf('ยูทูบ พรีเมียม'), 'youtube_premium');
      expect(keyOf('ไลน์'), 'line');
      expect(keyOf('ดิสนีย์พลัส'), 'disney_plus_hotstar');
      // ไม่มีวรรณยุกต์ = คนละคำ ไม่ใช่ "เน็ตฟลิกซ์"
      expect(keyOf('เนตฟลกซ'), isNull);
    });

    test('ชื่อที่ไม่ตรงบริการใดได้ null', () {
      expect(keyOf('ค่าฟิตเนส'), isNull);
      expect(keyOf('Netflix Family Share Group'), isNull);
      expect(keyOf(''), isNull);
      expect(keyOf('   '), isNull);
      expect(keyOf('+++'), isNull);
    });

    test('ต้องตรงทั้งคำ ไม่ใช่แค่ขึ้นต้นเหมือน', () {
      expect(keyOf('Net'), isNull);
      expect(keyOf('Netfli'), isNull);
      expect(keyOf('Spotif'), isNull);
    });

    test('YouTube กับ YouTube Music เป็นคนละบริการ', () {
      expect(keyOf('YouTube'), 'youtube_premium');
      expect(keyOf('YouTube Music'), 'youtube_music');
    });
  });

  group('normalizeServiceName', () {
    test('เหลือแต่ตัวอักษรกับตัวเลขแบบตัวพิมพ์เล็ก', () {
      expect(normalizeServiceName('Disney+ Hotstar'), 'disneyhotstar');
      expect(normalizeServiceName(' Microsoft 365 '), 'microsoft365');
      expect(normalizeServiceName('เน็ตฟลิกซ์'), 'เน็ตฟลิกซ์');
      expect(normalizeServiceName('ไมโครซอฟท์ 365'), 'ไมโครซอฟท์365');
    });
  });

  group('searchServiceIcons', () {
    List<String> keys(String query) =>
        searchServiceIcons(query).map((icon) => icon.key).toList();

    test('คำค้นที่ว่างหลังตัดเครื่องหมาย ได้ทุกบริการตามลำดับเดิม', () {
      for (final query in ['', '   ', '+ -']) {
        expect(
          searchServiceIcons(query),
          serviceIconCatalog,
          reason: '"$query"',
        );
      }
    });

    test('ตรงแค่บางส่วนของชื่อก็เจอ ต่างจากการจับคู่ชื่อในฟอร์ม', () {
      expect(keys('net'), ['netflix']);
      expect(matchServiceIcon('net'), isNull);
      expect(keys('flix'), ['netflix']);
    });

    test('ไม่สนตัวพิมพ์ ช่องว่าง และเครื่องหมาย เหมือนการจับคู่ชื่อ', () {
      expect(keys('DISNEY+'), ['disney_plus_hotstar']);
      expect(keys('disney hot'), ['disney_plus_hotstar']);
      expect(keys('play-station'), ['playstation_plus']);
    });

    test('เทียบกับชื่อเรียกอื่นรวมชื่อไทย', () {
      expect(keys('เน็ตฟ'), ['netflix']);
      expect(keys('hbo'), ['max']);
      expect(keys('สปอติ'), ['spotify']);
    });

    test('หลายบริการเรียงตามลำดับของ catalog', () {
      expect(keys('youtube'), ['youtube_premium', 'youtube_music']);
      expect(keys('google'), ['gemini', 'google_one']);
      expect(keys('plus'), [
        'disney_plus_hotstar',
        'chatgpt_plus',
        'notion',
        'icloud_plus',
        'dropbox',
        'playstation_plus',
      ]);
    });

    test('ไม่ตรงบริการใดได้รายการว่าง', () {
      expect(searchServiceIcons('ยิมใกล้บ้าน'), isEmpty);
    });
  });
}
