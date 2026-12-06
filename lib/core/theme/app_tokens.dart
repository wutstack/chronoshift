import 'package:chronoshifts/core/domain/date_status.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:flutter/material.dart';

// ── Pop Bento (ADR-0009) ────────────────────────────────────────
// ค่าทั้งหมดมาจาก `docs/done-tickets/pop-bento-tickets/spec.md` หัวข้อ Theme ดีไซน์อนุมัติแล้ว
// แทนทิศทางชั่วคราวของ today-tickets/04 (ADR-0008) — แก้หน้าตาที่นี่และใน
// app_theme.dart / app_palette.dart ไม่ใช่ในวิดเจ็ต

/// มุมโค้งจากดีไซน์ (ไม่ขึ้นกับธีม)
const radiusCard = 22.0;
const radiusButton = 20.0;
const radiusChip = 999.0;
const radiusSheet = 32.0;
const radiusInput = 18.0;
const radiusStatusChip = 999.0;

/// ช่องติ๊กว่าเสร็จ
const radiusCheckbox = 10.0;

/// กล่องไอคอนหน้าแถว เช่น แถวในหน้าตั้งค่า
const radiusIconTile = 14.0;

/// กล่อง bento การ์ดเด่น และการ์ดของโปรเจกต์
const radiusTile = 28.0;

/// มุมโค้งของ pill แถบล่าง ช่องที่ถูกเลือกในนั้น และปุ่ม +
const radiusNavPill = 30.0;
const radiusNavSegment = 24.0;
const radiusFab = 24.0;

/// ความเบลอของเนื้อหาที่เลื่อนผ่านใต้พื้นโปร่งของแถบล่าง
const glassBlurSigma = 14.0;

// ── การเคลื่อนไหว ──────────────────────────────────────────────
// ใช้คู่กับ [MotionContext.motion] เสมอ
// เพื่อให้ปิดได้เมื่อเครื่องตั้งลดการเคลื่อนไหว

/// ช่องติ๊กเด้งเป็นสีเต็ม
const motionTick = Duration(milliseconds: 180);
const Curve curveTick = Curves.easeOutBack;

/// งานที่ติ๊กยุบออกจากรายการ หลังค้างให้เห็นเครื่องหมายถูก [motionCollapseHold]
const motionCollapse = Duration(milliseconds: 460);
const motionCollapseHold = Duration(milliseconds: 650);
const Curve curveCollapse = Curves.easeInOutCubic;

/// ก้อนสีในแถบล่างเลื่อนไปช่องใหม่
const motionNav = Duration(milliseconds: 280);
const Curve curveNav = Curves.easeOutBack;

/// สีของก้อนเปลี่ยนพร้อมการเลื่อน แต่ไม่เด้งเกินปลาย — สีที่ lerp เลยปลายไป
/// จะเพี้ยนเป็นสีอื่นแวบหนึ่ง
const Curve curveNavFill = Curves.easeOutCubic;

/// เปลี่ยน Lens หรือมุมมองย่อย: จางเข้าและขยับขึ้น
const motionPage = Duration(milliseconds: 260);
const Curve curvePage = Curves.easeOutCubic;

/// sheet เลื่อนขึ้น และตัวเลือกในนั้นไล่ขึ้นห่างกัน [motionStagger]
const motionSheet = Duration(milliseconds: 320);
const motionStagger = Duration(milliseconds: 60);
const Curve curveSheet = Curves.easeOutCubic;

/// ปุ่ม + หมุนเป็น × ตอนเปิดตัวเลือก
const motionFab = Duration(milliseconds: 220);
const Curve curveFab = Curves.easeOutBack;

/// ตัวเลขใน bento นับขึ้น
const motionCount = Duration(milliseconds: 600);
const Curve curveCount = Curves.easeOutCubic;

/// กล่องเตือนนัดชนสั่นครั้งเดียว — ซ้ายขวาห้าช่วง แต่ละช่วงเร่งแล้วผ่อนตาม
/// [curveShake] (`ease-in-out` ต่อช่วงของ artboard)
const motionShake = Duration(milliseconds: 320);
const Curve curveShake = Curves.easeInOut;

/// พลุกระดาษเมื่อเคลียร์งานวันนี้ครบ — ชิ้นกระดาษพุ่งออกตาม [curveCelebrate]
/// และจางตาม [curveCelebrateFade] พร้อมกันตลอดระยะนี้ (artboard "Motion ·
/// กดเล่นได้")
const motionCelebrate = Duration(milliseconds: 900);
const Curve curveCelebrate = Curves.easeOutQuint;
const Curve curveCelebrateFade = Curves.easeInCubic;

/// สติกเกอร์ "เคลียร์งานวันนี้ครบแล้ว!" เด้งขึ้นบนเส้นเวลาเดียวกับพลุ เริ่มหลัง
/// พลุ [celebrateStickerDelay] และเด้งจนนิ่งใน [motionCelebrateSticker]
const celebrateStickerDelay = Duration(milliseconds: 120);
const motionCelebrateSticker = Duration(milliseconds: 360);
const Curve curveCelebrateSticker = Curves.easeOutBack;

/// หน้าเปิดแอป: จุดสองจุดเต้นรอบละ [motionSplashPulse] จนถึง [splashFadeStart]
/// แล้วจางออก [motionSplashFade] ก่อนพาเข้า Today — รวมราวสองวินาทีตาม
/// `spec/CONTEXT.md` ลดการเคลื่อนไหวแล้วข้าม splash ไปเลย
const motionSplashPulse = Duration(milliseconds: 1600);
const splashFadeStart = Duration(milliseconds: 1650);
const motionSplashFade = Duration(milliseconds: 460);

extension MotionContext on BuildContext {
  /// [duration] หรือศูนย์เมื่อเครื่องตั้งลดการเคลื่อนไหว
  ///
  /// วิดเจ็ตที่สลับเนื้อหาด้วยระยะศูนย์ต้องระวังเนื้อหาเดิมค้างหนึ่งเฟรม
  /// (`docs/troubleshooting/animated-switcher-zero-duration-overlap.md`)
  Duration motion(Duration duration) =>
      MediaQuery.disableAnimationsOf(this) ? Duration.zero : duration;
}

/// ความสูงมาตรฐานของ field/control ที่ต้องคงเป้าแตะอย่างน้อย 48px
const inputControlHeight = 50.0;

// ── ตารางรายชั่วโมงของมุมมองนัดหมาย ────────────────────────────

/// ความสูงของหนึ่งชั่วโมงบนตาราง
const hourHeight = 72.0;

/// บล็อกนัดสูงอย่างน้อยเท่านี้ นัดสั้น ๆ จะได้ยังมีชื่อให้อ่านและแตะติด
///
/// spec กำหนดอย่างน้อย 44 แต่บล็อกและปุ่มเข้าประชุมในบล็อกเป็นเป้าแตะ
/// ซึ่งแอปให้สูงอย่างน้อย 48 ทุกที่ (`MinTapTarget`)
const hourGridMinBlock = 48.0;

/// สีพื้นผิวและตัวอักษรที่ Material ColorScheme ไม่มีที่ให้เก็บ
///
/// อ่านผ่าน `Theme.of(context).extension<AppTokens>()!` หรือ `context.tokens`
/// วิดเจ็ตห้ามเช็ก `isDark` เอง — ถามผ่านเมธอดของคลาสนี้แทน
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.dark,
    required this.bg,
    required this.surface,
    required this.inset,
    required this.sunk,
    required this.line,
    required this.lineSoft,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.solid,
    required this.solidFg,
    required this.shadowCard,
    required this.shadowRaise,
    required this.glass,
  });

  final bool dark;

  /// พื้นหลังของหน้าจอ
  final Color bg;

  /// พื้นของการ์ด
  final Color surface;

  /// พื้นจมระดับหนึ่ง เช่น แถบสรุป
  final Color inset;

  /// พื้นจมระดับสอง เช่น รางของตัวสลับ
  final Color sunk;

  /// เส้นขอบ
  final Color line;

  /// เส้นคั่นบาง
  final Color lineSoft;

  /// ตัวอักษรหลัก
  final Color ink;

  /// ตัวอักษรรอง
  final Color ink2;

  /// ตัวอักษรจาง
  final Color ink3;

  /// พื้นทึบตัดกับพื้นหลัง เช่น ปุ่มบันทึกและปุ่ม + ของ Today
  final Color solid;

  /// ตัวอักษรบนพื้นทึบ
  final Color solidFg;

  final List<BoxShadow> shadowCard;
  final List<BoxShadow> shadowRaise;

  /// พื้นโปร่งของแถบล่าง วางบนเนื้อหาที่เบลอด้วย [glassBlurSigma]
  ///
  /// ทึบพอให้ชื่อช่องผ่าน 4.5:1 แม้เนื้อหาข้างใต้จะเป็นสีที่แย่ที่สุด
  /// (ดำในธีมสว่าง ขาวในธีมมืด) — ถ้าโปร่งกว่านี้ต้องตรวจ `contrast_test` ใหม่
  final Color glass;

  /// พื้นทึบของการ์ดนัดถัดไปบน Today — สีของ Time ทั้งสองธีม
  Color get heroFill => timeAccent.hex;

  /// ตัวอักษรหลักบน [heroFill]
  Color get heroInk => inkOnAccent;

  /// ตัวอักษรรองบน [heroFill]
  Color get heroInk2 => inkOnAccent2;

  /// ตัวอักษรบนป้ายพื้น [heroInk] ในการ์ดนัดถัดไป เช่น ป้าย "ถัดไป"
  Color get heroButtonInk => timeAccent.hex;

  /// แถบล่างของการ์ดนัดถัดไป (ออกเดินทาง / เข้าประชุม) — เกือบดำทั้งสองธีม
  Color get heroStrip => inkBox;

  /// ตัวอักษรหลักบน [heroStrip]
  Color get heroStripInk => inkBoxInk;

  /// ตัวอักษรรองบน [heroStrip]
  Color get heroStripInk2 => inkBoxInk2;

  /// กล่องพื้นเกือบดำที่วางบนพื้นทึบสีสด เช่น แถบล่างของการ์ดนัดถัดไป และ
  /// กล่องค่าเฉลี่ยบนการ์ดสรุปของ Sub
  ///
  /// พื้นสีสดเหมือนกันทั้งสองธีม กล่องและตัวอักษรข้างในจึงไม่เปลี่ยนตามธีม
  Color get inkBox => inkOnAccent;

  /// ตัวอักษรหลักบน [inkBox]
  Color get inkBoxInk => const Color(0xFFF5F4FA);

  /// ตัวอักษรรองบน [inkBox]
  Color get inkBoxInk2 => const Color(0xFFB3B1C2);

  /// ข้อความเลยกำหนดบนป้ายพื้น [inkOnAccent] เช่น ในกล่องงานวันนี้ของ Today
  ///
  /// ป้ายพื้นเกือบดำวางบนพื้นทึบสีสดซึ่งเหมือนกันทั้งสองธีม สีนี้จึงไม่เปลี่ยน
  /// ตามธีม ต่างจาก [statusOverdueFg] ที่วางบนพื้นของธีม
  Color get overdueOnInk => const Color(0xFFFF8A7A);

  /// พื้นของชิ้นที่ยกจากพื้นหลังโดยไม่ใช่การ์ดเนื้อหา เช่น ป้ายบริบทและ
  /// ปุ่มตั้งค่าบนหัวจอ และกล่องนัดหมายใน bento
  ///
  /// ธีมมืดเป็นพื้นจมที่สว่างกว่าพื้นหลัง ธีมสว่างเป็นพื้นขาวคู่เส้นขอบ
  /// [raisedBorder] หรือเงา ตาม artboard "Today · ธีมสว่าง"
  Color get raised => dark ? inset : surface;

  /// เส้นขอบของ [raised] — ธีมมืดไม่มีเส้น
  Color? get raisedBorder => dark ? null : sunk;

  /// พื้นของแถบท้ายการ์ด เช่น แถบ "เสร็จแล้ว" ของการ์ดโปรเจกต์ใน Space และงาน
  /// ที่เสร็จซึ่งกางอยู่ใต้แถบนั้น — จมกว่า [surface] นิดหนึ่ง ตาม artboard
  /// "Space" ธีมสว่างใช้สีพื้นหลังของจอ
  Color get cardBand => dark ? const Color(0xFF13131A) : bg;

  /// สีของชนิดเมื่อเป็นตัวอักษร เส้น หรือเครื่องหมายบนพื้นของธีม
  /// เช่น ขอบช่องที่โฟกัส และจุดบอกวันนี้ในปฏิทิน
  ///
  /// ธีมมืดใช้สีสด ([PaletteColor.light] ของ Time/Sub สว่างกว่า `hex` นิดหนึ่ง)
  /// ธีมสว่างใช้ [PaletteColor.deep] เพราะสีสดส่วนใหญ่จางเกินบนพื้นขาว
  Color accentInk(PaletteColor color) => dark ? color.light : color.deep;

  /// แถบโยงช่วงวันในปฏิทิน วางหลังเลขวันที่ใช้ [ink]
  Color rangeBandOf(PaletteColor color) =>
      dark ? color.hex.withValues(alpha: 0.18) : color.soft;

  /// เส้นขอบของสี่เหลี่ยมสีโปรเจกต์บนพื้นของธีม
  ///
  /// ธีมมืดไม่ต้องมี สีสดทุกสีเด่นบนพื้นเกือบดำอยู่แล้ว ธีมสว่างใช้ [inkOf]
  /// เพราะเขียวมะนาวกับเหลืองต่ำกว่า 3:1 บนพื้นขาว สี่เหลี่ยมจะจางจนเห็นไม่ชัด
  Color? swatchBorderOf(PaletteColor color) => dark ? null : inkOf(color);

  /// เส้นขอบของพื้นทึบสีข้อมูลบนพื้นหลังของจอ เช่น บล็อกนัดบนตารางรายชั่วโมง
  ///
  /// ธีมสว่างเหมือน [swatchBorderOf] ธีมมืดไม่ต้องมีขอบถ้าสีพื้นเห็นชัดอยู่แล้ว
  /// แต่สีที่ผู้ใช้กำหนดเองแบบเข้มได้ไม่ถึง 3:1 บนพื้นเกือบดำ บล็อกจะกลืน
  /// ไปกับพื้น จึงใช้เฉดสว่างของสีเดียวกันเป็นขอบ
  Color? fillEdgeOf(PaletteColor color) {
    if (!dark) return swatchBorderOf(color);
    return contrastRatio(color.hex, bg) >= 3 ? null : color.light;
  }

  /// พื้นหลังอ่อนของสีจากจานสี
  ///
  /// ธีมมืดใช้สีหลักผสมความโปร่งใสแทนเฉด soft ของธีมสว่าง เพราะเฉด soft
  /// ถูกออกแบบมาให้วางบนพื้นขาว เอาไปวางบนพื้นมืดจะสว่างจนแสบตา
  Color surfaceOf(PaletteColor color) =>
      dark ? color.hex.withValues(alpha: 0.14) : color.soft;

  /// สีตัวอักษร/ไอคอนที่วางบน [surfaceOf] ของสีเดียวกัน
  ///
  /// ผ่าน 4.5:1 เสมอ เพราะสีหมวดหมู่บางสีอ่อนเกินจะเป็นตัวอักษร
  /// ธีมมืดเทียบกับพื้นอ่อนบน [sunk] ซึ่งสว่างสุด จึงอ่านออกบนพื้นชั้นอื่นด้วย
  Color inkOf(PaletteColor color) => dark
      ? readableOn(
          Color.alphaBlend(color.hex.withValues(alpha: 0.14), sunk),
          color.light,
          step: 0.02,
        )
      : readableOn(
          Color.alphaBlend(color.soft, surface),
          color.deep,
          step: -0.02,
        );

  /// สีตัวอักษรบนพื้นทึบที่เป็นสีอะไรก็ได้ เช่น แถบงานบนไทม์ไลน์
  ///
  /// เลือกระหว่าง [inkOnAccent] กับขาวตัวที่ contrast สูงกว่า สีสดของ Pop Bento
  /// ได้ตัวอักษรเกือบดำ ส่วนสีเข้มที่ผู้ใช้กำหนดเองได้ตัวขาว
  ///
  /// สีกลาง ๆ บางสีที่ผู้ใช้กำหนดเองได้ไม่ถึง 4.5:1 ทั้งกับเกือบดำและขาว
  /// (เช่น ชมพูเข้มกลาง) กรณีนั้นใช้ดำสนิท ดำสนิทกับขาวตัวใดตัวหนึ่งผ่าน
  /// อย่างน้อย 4.58:1 เสมอ (จุดที่สองฝั่งเท่ากัน)
  Color inkOnFill(Color fill) {
    const white = Color(0xFFFFFFFF);
    const black = Color(0xFF000000);
    final best = contrastRatio(inkOnAccent, fill) >= contrastRatio(white, fill)
        ? inkOnAccent
        : white;
    if (contrastRatio(best, fill) >= minTextContrast) return best;
    return contrastRatio(black, fill) >= contrastRatio(white, fill)
        ? black
        : white;
  }

  /// ตัวอักษรของไอคอนบริการบนสีแบรนด์
  ///
  /// สีตัวอักษรของ catalog ผ่านแค่เกณฑ์ตัวอักษรใหญ่ (3:1 เช่น ขาวบนฟ้าของ
  /// iCloud+ ได้ 3.17:1) ไอคอนเล็กที่ตัวอักษรเล็กกว่า [minLargeBoldTextSize]
  /// ต้องถึง 4.5:1 ถ้าสีของ catalog ไม่ถึงใช้ [inkOnFill] แทน
  Color brandLetterInk({
    required Color fill,
    required Color letter,
    required bool largeText,
  }) {
    final needed = largeText ? minLargeTextContrast : minTextContrast;
    return contrastRatio(letter, fill) >= needed ? letter : inkOnFill(fill);
  }

  /// เส้นขอบของพื้นทึบสีข้อมูลที่แทบเป็นสีเดียวกับการ์ด เช่น ไอคอนพื้นขาว
  /// ของ Notion บนการ์ดขาวในธีมสว่าง `null` = ไม่ต้องมีขอบ
  ///
  /// สีสดอื่นแยกจากการ์ดได้ด้วยเฉดสีแม้ contrast ต่ำ (เขียวมะนาวของหมวดเพลง
  /// ได้ 1.28:1 บนพื้นขาวแต่ยังเห็นเป็นก้อนชัด) จึงมีขอบเฉพาะสีที่ต่างจากการ์ด
  /// ไม่ถึง [_minFillSeparation]
  Color? blendingFillEdgeOf(Color fill) =>
      contrastRatio(fill, surface) < _minFillSeparation ? line : null;

  static const _minFillSeparation = 1.2;

  // ── ไทม์ไลน์ (artboard "Time · ไทม์ไลน์") ──────────────────────

  /// พื้นของคอลัมน์ชื่อและคอลัมน์วันธรรมดาบนไทม์ไลน์
  Color get timelineDay => surface;

  /// คอลัมน์เสาร์–อาทิตย์ เข้มกว่าวันธรรมดาทั้งสองธีม
  Color get timelineWeekend => dark ? bg : inset;

  /// พื้นจางสี Today ที่ทับคอลัมน์วันนี้ทั้งบนหัวตารางและบนราง
  Color get timelineTodayFill =>
      todayAccent.hex.withValues(alpha: dark ? 0.07 : 0.22);

  /// เส้นวันนี้และชื่อวันของวันนี้บนหัวตาราง
  Color get timelineTodayInk => accentInk(todayAccent);

  /// ทุกพื้นที่แถบบนไทม์ไลน์วางทับได้ เส้นและเครื่องหมายต้องเห็นชัดบนทุกอัน
  List<Color> get timelineGrounds => [
    timelineDay,
    timelineWeekend,
    Color.alphaBlend(timelineTodayFill, timelineDay),
    Color.alphaBlend(timelineTodayFill, timelineWeekend),
  ];

  /// พื้นจางของแถบโปรเจกต์ — สีโปรเจกต์ 16% ตามดีไซน์
  Color timelineBandOf(PaletteColor color) =>
      color.hex.withValues(alpha: 0.16);

  /// ขอบของแถบโปรเจกต์
  ///
  /// ดีไซน์ใช้สีโปรเจกต์ 40% ซึ่งจางเกิน 3:1 บนพื้นของรางแทบทุกสี (ชมพูได้
  /// 2.2:1 บนพื้นมืด เขียวมะนาวได้ 1.03:1 บนพื้นขาว) แถบนี้บอกช่วงวันของ
  /// โปรเจกต์ซึ่งไม่มีที่อื่นบนจอบอก จึงเริ่มที่ 40% แล้วเข้มขึ้นจนเห็นชัด
  Color timelineBandEdgeOf(PaletteColor color) =>
      _timelineMark(color, from: 0.4);

  /// เส้นประของแถบงานที่เสร็จแล้ว จางกว่าแถบทึบแต่ยังเห็นชัด 3:1
  Color timelineDoneEdgeOf(PaletteColor color) =>
      _timelineMark(color, from: 0.55);

  /// ขอบของแถบงานทึบ
  ///
  /// ธีมสว่างเหมือน [swatchBorderOf] ธีมมืดไม่ต้องมีขอบถ้าสีพื้นเห็นชัด
  /// อยู่แล้ว แบบเดียวกับ [fillEdgeOf] แต่เทียบกับพื้นของรางทุกแบบแทน [bg]
  Color? timelineBarEdgeOf(PaletteColor color) {
    if (!dark) return swatchBorderOf(color);
    return _weakestOnTimeline(color.hex) >= minMarkContrast
        ? null
        : color.light;
  }

  /// ตัวอักษรบนชิปวันที่ที่ขอบไทม์ไลน์ ซึ่งเป็นพื้น [sunk]
  Color timelineChipInkOf(PaletteColor color) => dark
      ? readableOn(sunk, color.light, step: 0.02)
      : readableOn(sunk, color.deep, step: -0.02);

  /// สีโปรเจกต์ที่โปร่งน้อยที่สุดตั้งแต่ [from] ขึ้นไปที่เห็นชัด 3:1 บนทุก
  /// พื้นของราง ธีมสว่างเริ่มจากเฉดเข้มเพราะสีสดบนพื้นขาวไม่ถึงแม้ทึบเต็ม
  /// ถ้าทึบเต็มก็ยังไม่ถึง (สีเข้มที่ผู้ใช้กำหนดเองบนพื้นมืด) ใช้เฉดสว่าง
  Color _timelineMark(PaletteColor color, {required double from}) {
    final ink = dark ? color.hex : color.deep;
    for (var step = (from * 20).round(); step <= 20; step++) {
      final mark = ink.withValues(alpha: step / 20);
      if (_weakestOnTimeline(mark) >= minMarkContrast) return mark;
    }
    return dark ? color.light : color.deep;
  }

  /// contrast ต่ำสุดของ [mark] เมื่อวางบนพื้นของรางแต่ละแบบ
  double _weakestOnTimeline(Color mark) => timelineGrounds
      .map((ground) => contrastRatio(Color.alphaBlend(mark, ground), ground))
      .reduce((a, b) => a < b ? a : b);

  /// สีตัวอักษร/ไอคอนที่วางบนพื้นทึบของสี accent (ไม่ใช่บน [surfaceOf])
  ///
  /// เกือบดำทั้งสองธีมเพราะพื้นที่มันวางอยู่คือ `hex` ซึ่งเป็นสีสดเดียวกัน
  /// ทั้งสองธีม — ตัวที่เปลี่ยนตามธีมคือพื้นอ่อน ไม่ใช่พื้นทึบ
  Color get inkOnAccent => const Color(0xFF0D0D12);

  /// ตัวอักษรรองบนพื้นทึบสีสด เช่น คำบรรยายในการ์ดสรุปของ Space
  Color get inkOnAccent2 => const Color(0xE60D0D12);

  /// เส้นขอบของตัวควบคุมที่ยังไม่ถูกเลือก เช่น ช่องติ๊กที่ยังไม่ติ๊ก
  ///
  /// เข้มกว่า [line] เพราะเป็นขอบของสิ่งที่กดได้ ไม่ใช่เส้นแบ่งเฉย ๆ
  /// ต้องผ่าน 3:1 บนทุกพื้นที่ตัวควบคุมวาง
  Color get controlBorder =>
      dark ? const Color(0xFF6E6C80) : const Color(0xFF7C7A90);

  // สีสถานะของ Pop Bento — พื้นกับตัวอักษรเป็นคู่ที่ตรวจ contrast แล้ว
  static const _overdue = Color(0xFFFF6B5B);

  /// สีพื้นชิปสถานะที่ยังอยู่ในช่วงทำงาน
  Color get statusActiveBg =>
      dark ? const Color(0xFF232340) : const Color(0xFFE6E9FF);

  /// สีตัวอักษรชิปสถานะที่ยังอยู่ในช่วงทำงาน
  Color get statusActiveFg => dark ? timeAccent.light : timeAccent.deep;

  /// สีพื้นชิปสถานะเลยกำหนด
  Color get statusOverdueBg =>
      dark ? const Color(0xFF3A1D1B) : const Color(0xFFFFE4E0);

  /// สีเส้นขอบชิปและปุ่มลบของสถานะเลยกำหนด
  Color get statusOverdueBorder =>
      dark ? _overdue.withValues(alpha: 0.35) : const Color(0xFFF5C3BC);

  /// สีตัวอักษรและไอคอนของสถานะเลยกำหนด
  ///
  /// ต่างจาก [statusOverdueFill] เพราะสีทึบตัวเดียวกันอ่านไม่ออกบนพื้นสว่าง
  Color get statusOverdueFg =>
      dark ? const Color(0xFFFF8A7A) : const Color(0xFFB83222);

  /// พื้นทึบของปุ่มอันตรายและชิปเวลาชน ใช้คู่กับ [inkOnAccent] ทั้งสองธีม
  Color get statusOverdueFill => _overdue;

  /// พื้นทึบของป้าย "!" วันที่มีนัดชน และกล่องไอคอนของแถบเตือนนัดชน
  ///
  /// ธีมสว่างใช้แดงเข้มแทนสีทึบสด เพราะ [statusOverdueFill] ได้ไม่ถึง 3:1
  /// บนพื้นสว่าง ป้ายเล็กจะจางจนไม่เห็น
  Color get conflictBadgeFill => dark ? _overdue : statusOverdueFg;

  /// "!" และไอคอนบน [conflictBadgeFill]
  Color get conflictBadgeInk =>
      dark ? inkOnAccent : const Color(0xFFFFFFFF);

  /// พื้นโปร่งของช่วงที่นัดทับกันบนแถบตาราง ขอบเป็น [statusOverdueFg]
  /// ต้องโปร่งพอให้เห็นบล็อกนัดที่อยู่ข้างใต้
  Color get conflictBand => _overdue.withValues(alpha: dark ? 0.35 : 0.25);

  /// สีพื้นชิปสถานะอนาคต
  Color get statusFutureBg =>
      dark ? const Color(0xFF3A3115) : const Color(0xFFFFF3C4);

  /// สีตัวอักษรชิปสถานะอนาคต
  Color get statusFutureFg => dark ? todayAccent.hex : todayAccent.deep;

  /// สีพื้นชิปที่ไม่มีวันที่
  Color get statusNoneBg => sunk;

  /// สีตัวอักษรชิปที่ไม่มีวันที่
  Color get statusNoneFg => ink2;

  /// คู่สีของชิปสถานะตามธีมปัจจุบัน
  ({Color background, Color foreground}) statusChipColors(DateStatus status) =>
      switch (status) {
        DateStatus.active => (
          background: statusActiveBg,
          foreground: statusActiveFg,
        ),
        DateStatus.overdue => (
          background: statusOverdueBg,
          foreground: statusOverdueFg,
        ),
        DateStatus.future => (
          background: statusFutureBg,
          foreground: statusFutureFg,
        ),
        DateStatus.none => (
          background: statusNoneBg,
          foreground: statusNoneFg,
        ),
      };

  // ไม่มีที่ไหนต้องก็อปทีละฟิลด์ ถ้าวันหนึ่งต้องการค่อยเติมพารามิเตอร์
  @override
  AppTokens copyWith() => this;

  // ธีมสลับแบบทันที ไม่ได้ไล่เฉดระหว่างทาง — สลับที่ครึ่งทางพอ
  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return t < 0.5 ? this : other;
  }
}

extension AppTokensX on BuildContext {
  /// ทางลัดอ่าน token ของธีมปัจจุบัน
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;
}
