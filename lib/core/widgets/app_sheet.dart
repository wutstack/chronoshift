import 'dart:async';
import 'dart:math' as math;

import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:flutter/material.dart';

/// เปิด bottom sheet ของแอป — ฟอร์มทุกชนิดใช้ตัวนี้ตัวเดียวกัน
///
/// ทุกฟอร์ม (โปรเจกต์ · งาน · นัดหมาย · บริการ) หน้าตาเหมือนกันหมด ถ้าปล่อยให้
/// แต่ละ ticket สร้างเอง มันจะค่อย ๆ เพี้ยนออกจากกัน
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    // ต้องเป็น Navigator ราก ไม่งั้น sheet ที่เปิดจากในหน้าของ Lens จะถูก push
    // เข้า Navigator ของสาขานั้น แล้วไปโผล่ "ใต้" แถบล่างที่ shell วางทับอยู่
    // ปุ่มในแถบล่างของ sheet จะกดไม่ได้เพราะโดนแถบล่างของแอปกินคลิกไป
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    sheetAnimationStyle: modalAnimation(context),
    builder: builder,
  );
}

/// จังหวะขึ้นและหายของทุกอย่างที่ลอยทับจอ: sheet กล่องยืนยัน และแถบแจ้งผล
/// ตาม [motionSheet] ลดการเคลื่อนไหวแล้วขึ้นและหายทันที — ค่าตั้งต้นของ
/// Material ไม่สนการลดการเคลื่อนไหวของเครื่อง
AnimationStyle modalAnimation(BuildContext context) {
  final duration = context.motion(motionSheet);
  return AnimationStyle(
    duration: duration,
    reverseDuration: duration,
    curve: curveSheet,
  );
}

/// ระยะล่างของแถบปุ่มใน sheet: พ้นคีย์บอร์ด หรือพ้นขอบล่างของระบบ
///
/// `showModalBottomSheet` เว้น safe area ให้ทุกด้านยกเว้นด้านล่าง
/// จึงต้องเว้นเองแบบเดียวกับ `LensNavBar` ปุ่มจะได้ไม่ไปชนแถบท่าทางของระบบ
double sheetBarBottomInset(BuildContext context) {
  final media = MediaQuery.of(context);
  final keyboard = media.viewInsets.bottom;
  if (keyboard > 0) return 8 + keyboard;
  return 18 +
      math.max(media.viewPadding.bottom, media.systemGestureInsets.bottom);
}

/// จำกัดขนาดตัวอักษรของแถบปุ่มล่าง
///
/// แถบไม่เลื่อนไปกับเนื้อหา ตัวใหญ่กว่านี้จะดันเนื้อฟอร์มจนไม่เหลือที่
/// และคำบนปุ่มบันทึกจะถูกย่อจนเล็กกว่าตัวอักษรปกติ
Widget sheetBarTextScale({required Widget child}) =>
    MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: child);

/// โครงของ sheet: มือจับ หัวข้อ เนื้อที่เลื่อนได้ และแถบปุ่มด้านล่าง
///
/// ฟอร์มบนโครงใหม่ของ Pop Bento (ticket 04) ตั้ง [closable] หัวข้อตัวใหญ่มีปุ่ม
/// ปิดวงกลมทางขวา และมีไอคอน [icon] ในสี่เหลี่ยมสีของชนิดถ้าส่งมา sheet ที่ยัง
/// ไม่ย้ายเป็นหัวข้อเล็กกับจุดสีแบบเดิม
class SheetShell extends StatelessWidget {
  const SheetShell({
    required this.title,
    required this.accent,
    required this.children,
    this.bottomBar,
    this.icon,
    this.closable = false,
    this.onClose,
    this.fill = false,
    super.key,
  });

  final String title;
  final PaletteColor accent;
  final List<Widget> children;
  final Widget? bottomBar;

  /// ไอคอนของชนิด เช่น เครื่องหมายถูกของงาน ใช้คู่กับ [closable]
  final IconData? icon;

  /// มีปุ่มปิดวงกลมบนหัว แทนปุ่ม "ยกเลิก" ในแถบล่าง
  final bool closable;

  /// `null` = ปิด sheet ด้วย Navigator
  final VoidCallback? onClose;

  /// สูงเต็มเท่าที่ sheet สูงได้เสมอ ไม่หดตามเนื้อหา เช่น ตัวเลือกไอคอนที่
  /// รายการสั้นลงระหว่างค้นหา ถ้าหดตาม sheet จะกระตุกขึ้นลงทุกตัวที่พิมพ์
  final bool fill;

  /// เหนือคีย์บอร์ดเหลือน้อยกว่านี้ หัวข้อจะกินที่จนมองไม่เห็นช่องที่กำลังพิมพ์
  static const _minVisibleHeight = 420.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final height = MediaQuery.sizeOf(context).height;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final cramped = keyboard > 0 && height - keyboard < _minVisibleHeight;
    final maxHeight = cramped ? height : height * 0.9;
    final body = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );

    return Container(
      constraints: BoxConstraints(
        minHeight: fill ? maxHeight : 0,
        maxHeight: maxHeight,
      ),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(radiusSheet),
        ),
        boxShadow: t.shadowRaise,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!cramped) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 11, 0, 3),
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: t.line,
                  borderRadius: BorderRadius.circular(radiusChip),
                ),
              ),
            ),
            if (closable)
              _FormHeader(
                title: title,
                accent: accent,
                icon: icon,
                onClose: onClose,
              )
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
                child: Row(
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent.hex,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (fill) Expanded(child: body) else Flexible(child: body),
          ?bottomBar,
        ],
      ),
    );
  }
}

/// หัวของฟอร์มบนโครงใหม่: ไอคอนในสี่เหลี่ยมสีของชนิด หัวข้อ และปุ่มปิดวงกลม
class _FormHeader extends StatelessWidget {
  const _FormHeader({
    required this.title,
    required this.accent,
    required this.icon,
    required this.onClose,
  });

  final String title;
  final PaletteColor accent;
  final IconData? icon;
  final VoidCallback? onClose;

  static const _iconBox = 36.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final kind = icon;

    // หัวไม่เลื่อนไปกับเนื้อฟอร์ม จำกัดตัวอักษรแบบเดียวกับแถบปุ่มล่าง
    return sheetBarTextScale(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 4, 10, 8),
        child: Row(
          children: [
            if (kind != null) ...[
              ExcludeSemantics(
                child: Container(
                  width: _iconBox,
                  height: _iconBox,
                  decoration: BoxDecoration(
                    color: accent.hex,
                    borderRadius: BorderRadius.circular(radiusCheckbox + 2),
                  ),
                  child: Icon(kind, size: 20, color: t.inkOnAccent),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Semantics(
                // Android ประกาศ heading จาก headingLevel เท่านั้น
                // (docs/troubleshooting/talkback-heading-not-announced.md)
                header: true,
                headingLevel: 2,
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
            const SizedBox(width: 8),
            SheetCloseButton(
              onTap: onClose ?? () => unawaited(Navigator.maybePop(context)),
            ),
          ],
        ),
      ),
    );
  }
}

/// ปุ่มปิดวงกลมมุมขวาบนของ sheet
class SheetCloseButton extends StatelessWidget {
  const SheetCloseButton({required this.onTap, super.key});

  final VoidCallback onTap;

  static const _size = 44.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      button: true,
      label: 'ปิด',
      child: GestureDetector(
        onTap: onTap,
        child: MinTapTarget(
          child: Container(
            width: _size,
            height: _size,
            decoration: BoxDecoration(shape: BoxShape.circle, color: t.sunk),
            child: ExcludeSemantics(
              child: Icon(Icons.close_rounded, size: 20, color: t.ink),
            ),
          ),
        ),
      ),
    );
  }
}

/// ป้ายกำกับเหนือช่องกรอกแต่ละช่อง
class SheetField extends StatelessWidget {
  const SheetField({
    required this.label,
    required this.child,
    this.hint,
    super.key,
  });

  final String label;
  final Widget child;

  /// ข้อความจางชิดขวาของป้าย เช่น "ไม่บังคับ" หรือชื่อสีที่เลือกอยู่
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = Theme.of(
      context,
    ).textTheme.labelLarge!.copyWith(fontWeight: FontWeight.w600);

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            // ไม่พอวางแถวเดียวให้ป้ายขึ้นบรรทัดใหม่ทั้งก้อน ถ้าใช้ Row ป้ายยาว
            // เช่น ยอดเฉลี่ยหลายหลัก จะบีบชื่อช่องจนเหลือตัวอักษรละบรรทัด
            child: SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                children: [
                  Text(label, style: style.copyWith(color: t.ink2)),
                  // บอกข้อมูลจริง เช่น จำนวนวันที่เหลือ จึงต้องอ่านออก
                  if (hint != null)
                    Text(
                      hint!,
                      style: style.copyWith(
                        color: t.ink2,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                ],
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// หน้าตาช่องกรอกของฟอร์มให้เข้าชุดกับ `AppDateField` [accent] คือสีขอบตอนโฟกัส
///
/// ครอบที่ฟอร์มไม่ใช่ตั้งใน `AppTheme` เพราะธีมแอปจะกินช่องกรอกของ picker
/// ของ Material ไปด้วย
ThemeData sheetFieldTheme(
  BuildContext context, {
  PaletteColor accent = spaceAccent,
}) {
  final theme = Theme.of(context);
  final t = context.tokens;
  final error = theme.colorScheme.error;
  final subtext = theme.textTheme.labelSmall!;

  OutlineInputBorder border(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusInput),
        borderSide: BorderSide(color: color, width: width),
      );

  return theme.copyWith(
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: t.accentInk(accent),
      selectionColor: accent.hex.withValues(alpha: 0.3),
      selectionHandleColor: t.accentInk(accent),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      // ตัวอย่างในช่องกรอกยาวกว่าช่องตอนตัวอักษรใหญ่ ต้องอ่านครบ ไม่ถูกตัด
      hintMaxLines: 2,
      filled: true,
      fillColor: t.inset,
      hintStyle: theme.textTheme.bodyMedium!.copyWith(color: t.ink2),
      helperStyle: subtext.copyWith(color: t.ink2),
      counterStyle: subtext.copyWith(color: t.ink2),
      errorStyle: subtext.copyWith(color: error),
      errorMaxLines: 2,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
      enabledBorder: border(t.line, width: 1.5),
      focusedBorder: border(t.accentInk(accent), width: 2),
      errorBorder: border(error, width: 1.5),
      focusedErrorBorder: border(error, width: 2),
    ),
  );
}

/// คีย์บอร์ดบังช่องด้านล่างบนจอเล็ก ช่องหลายบรรทัดก็ไม่มีปุ่ม Done
/// แตะที่อื่นจึงต้องปิดคีย์บอร์ดได้เสมอ
void dismissKeyboardOnTapOutside(PointerDownEvent _) =>
    FocusManager.instance.primaryFocus?.unfocus();

/// ปุ่มล้างข้อความมุมขวาของช่องกรอก เป้าแตะ 48px แบบเดียวกับ `AppDateField`
class SheetClearButton extends StatelessWidget {
  const SheetClearButton({required this.label, required this.onTap, super.key});

  /// สิ่งที่ screen reader อ่าน เช่น "ล้างชื่อ"
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: MinTapTarget(
          child: ExcludeSemantics(
            child: Icon(
              Icons.close_rounded,
              size: 18,
              color: context.tokens.ink3,
            ),
          ),
        ),
      ),
    );
  }
}

/// ช่องชื่อที่บังคับกรอก มีปุ่มล้าง ข้อความเตือน และตัวนับเมื่อใกล้เต็ม
///
/// ไม่ตั้ง `maxLength` โดยตั้งใจ ดู `validateName` ใน
/// `core/domain/name_rules.dart`
class SheetNameField extends StatelessWidget {
  const SheetNameField({
    required this.controller,
    required this.focusNode,
    required this.hintText,
    required this.maxLength,
    required this.clearLabel,
    required this.onChanged,
    required this.onClear,
    this.errorText,
    this.autofocus = false,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final int maxLength;
  final String clearLabel;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final String? errorText;
  final bool autofocus;

  /// เริ่มโชว์ตัวนับเมื่อเหลือที่น้อยกว่านี้
  static const _counterMargin = 20;

  @override
  Widget build(BuildContext context) {
    final length = controller.text.trim().length;

    return TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      style: Theme.of(context).textTheme.bodyMedium,
      textCapitalization: TextCapitalization.sentences,
      onTapOutside: dismissKeyboardOnTapOutside,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hintText,
        errorText: errorText,
        counterText: length >= maxLength - _counterMargin
            ? '$length/$maxLength'
            : null,
        suffixIcon: controller.text.isEmpty
            ? null
            : SheetClearButton(label: clearLabel, onTap: onClear),
      ),
    );
  }
}

/// ช่องข้อความหลายบรรทัด ขยายตามเนื้อหาจนถึง [_maxLines] แล้วเลื่อนในช่องเอง
///
/// ถือ state เองเพราะข้อความในช่องนี้ไม่มีผลกับปุ่มบันทึก ไม่ต้องวาดทั้งฟอร์ม
/// ใหม่ทุกตัวอักษร ฐานข้อมูลไม่จำกัดความยาวช่องแบบนี้ จึงไม่ตั้งเพดานความยาว
class SheetLongTextField extends StatefulWidget {
  const SheetLongTextField({
    required this.controller,
    required this.label,
    required this.hintText,
    required this.clearLabel,
    required this.minLines,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String hintText;
  final String clearLabel;
  final int minLines;

  /// ยาวกว่านี้ช่องจะดันปุ่มและช่องอื่นหลุดจอตอนคีย์บอร์ดเปิด
  static const _maxLines = 8;

  /// เว้นที่ขวาให้ข้อความไม่วิ่งไปใต้ปุ่มล้าง
  static const _clearButtonInset = 44.0;

  @override
  State<SheetLongTextField> createState() => _SheetLongTextFieldState();
}

class _SheetLongTextFieldState extends State<SheetLongTextField> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _clear() {
    setState(widget.controller.clear);
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text;
    final hasText = text.isNotEmpty;

    return SheetField(
      label: widget.label,
      hint: 'ไม่บังคับ',
      child: Stack(
        children: [
          TextField(
            controller: widget.controller,
            focusNode: _focus,
            style: Theme.of(context).textTheme.bodyMedium,
            minLines: widget.minLines,
            maxLines: SheetLongTextField._maxLines,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            textCapitalization: TextCapitalization.sentences,
            onTapOutside: dismissKeyboardOnTapOutside,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: widget.hintText,
              hintMaxLines: SheetLongTextField._maxLines,
              // กด "บันทึก" แล้วช่องนี้ถูก trim เป็นค่าว่าง บอกก่อนจะได้ไม่งง
              helperText: hasText && text.trim().isEmpty
                  ? 'มีแต่ช่องว่าง จะไม่ถูกบันทึก'
                  : null,
              contentPadding: EdgeInsets.fromLTRB(
                13,
                13,
                hasText ? SheetLongTextField._clearButtonInset : 13,
                13,
              ),
            ),
          ),
          if (hasText)
            Positioned(
              top: 0,
              right: 0,
              child: SheetClearButton(
                label: widget.clearLabel,
                onTap: _clear,
              ),
            ),
        ],
      ),
    );
  }
}

/// ถามยืนยันก่อนลบ คืน `true` เมื่อผู้ใช้ยืนยัน
///
/// การลบไม่มีปุ่มย้อนกลับ และปุ่มลบอยู่ติดกับปุ่มบันทึก จะแตะพลาดได้ง่าย
Future<bool> confirmSheetDelete(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final t = context.tokens;
  final confirmed = await showDialog<bool>(
    context: context,
    animationStyle: modalAnimation(context),
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('ยกเลิก'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: t.statusOverdueFill,
            foregroundColor: t.inkOnAccent,
          ),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          // ปุ่มในกล่องแคบ ถ้าขึ้นบรรทัดใหม่คำอังกฤษจะหักกลางคำ
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(confirmLabel)),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// คำเตือนใต้ช่องกรอกที่ค่ายังใช้ไม่ได้ เช่น วันจบมาก่อนวันเริ่ม
///
/// อยู่คู่กับ [SheetField] ที่นี่เพราะทุกฟอร์มมีกติกาที่ต้องเตือนแบบเดียวกัน
/// และสีต้องมาจาก `colorScheme.error` ที่เดียว ไม่ใช่ต่างฟอร์มต่างหยิบ
class SheetError extends StatelessWidget {
  const SheetError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        message,
        style: theme.textTheme.labelSmall!.copyWith(
          color: theme.colorScheme.error,
        ),
      ),
    );
  }
}

/// ผลของการทำงานในแผงตั้งค่า เช่น ส่งออกแล้ว หรือซิงก์ไม่สำเร็จ
///
/// มีไอคอนเสมอ ไม่สื่อด้วยสีอย่างเดียว และอ่านออกเสียงทันทีที่ข้อความเปลี่ยน
class SheetStatusMessage extends StatelessWidget {
  const SheetStatusMessage(this.message, {this.isError = false, super.key});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final color = isError ? t.statusOverdueFg : t.ink2;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          isError ? Icons.error_outline_rounded : Icons.info_outline_rounded,
          size: 14,
          color: color,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.labelSmall!.copyWith(color: color),
            ),
          ),
        ),
      ],
    );
  }
}

/// แจ้งผลด้วยแถบลอยเหนือแถบล่างของแอป ใช้ได้แม้ sheet ที่สั่งงานจะปิดไปแล้ว
///
/// รับ [messenger] ที่เก็บไว้ก่อนเริ่มงาน เพราะ context ของ sheet ใช้ไม่ได้แล้ว
/// แถบต่อไปจะรอคิวจนแถบนี้จบ จึงไม่มีสองแถบซ้อนกัน
void showAppMessage(ScaffoldMessengerState messenger, String message) {
  if (!messenger.mounted) return;
  final media = MediaQuery.of(messenger.context);
  final navBar =
      _navBarClearance +
      math.max(media.viewPadding.bottom, media.systemGestureInsets.bottom);
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      // แถบล่างของแอปอยู่ใน body ของ Scaffold ต้องลอยเหนือมันเอง
      margin: EdgeInsets.fromLTRB(16, 0, 16, navBar),
      // เวลาแสดงนับเองตามที่เห็นจริง ไม่ใช้ตัวจับเวลาของ ScaffoldMessenger
      persist: true,
      content: _ReadingTimeMessage(message),
    ),
    snackBarAnimationStyle: modalAnimation(messenger.context),
  );
}

const _navBarClearance = 96.0;

/// ความสูงของปุ่มหลักเต็มความกว้างในฟอร์มบนโครงใหม่และตัวเลือกวันที่
const primaryButtonHeight = 56.0;

/// ข้อความที่นับเวลาอ่านเฉพาะตอนผู้ใช้มองเห็นจริง แล้วค่อยปิดตัวเอง
///
/// แถบลอยอยู่ใต้ modal ทุกชนิด ถ้าใช้เวลาตายตัว มันจะหมดเวลาไปใต้ sheet
/// กฎเดียวนี้จึงครอบทุกจังหวะ: จบตอนมี modal, modal เปิดทับตอนกำลังแสดง,
/// หรือแอปถูกพับลง เวลาหยุดนับจนกว่าจะกลับมาเห็น
class _ReadingTimeMessage extends StatefulWidget {
  const _ReadingTimeMessage(this.message);

  final String message;

  @override
  State<_ReadingTimeMessage> createState() => _ReadingTimeMessageState();
}

class _ReadingTimeMessageState extends State<_ReadingTimeMessage> {
  static const _readingTime = Duration(seconds: 5);
  static const _tick = Duration(milliseconds: 250);

  Duration _remaining = _readingTime;
  bool _routeOnTop = true;
  ScaffoldMessengerState? _messenger;
  late final Timer _timer = Timer.periodic(_tick, _onTick);

  @override
  void initState() {
    super.initState();
    // เรียกเพื่อให้ late final เริ่มนับตั้งแต่ตอนนี้
    _timer.isActive;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // แถบอยู่ใน route ของหน้าหลัก มี route ไหนทับอยู่ค่านี้จะเป็น false
    _routeOnTop = ModalRoute.isCurrentOf(context) ?? true;
    _messenger = ScaffoldMessenger.maybeOf(context);
  }

  void _onTick(Timer timer) {
    final state = WidgetsBinding.instance.lifecycleState;
    final foreground = state == null || state == AppLifecycleState.resumed;
    if (!_routeOnTop || !foreground) return;
    _remaining -= _tick;
    if (_remaining > Duration.zero) return;
    timer.cancel();
    _messenger?.hideCurrentSnackBar();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text(widget.message);
}

/// รันงานที่ผู้ใช้ปิด sheet หนีได้ แล้วแจ้งผลให้เห็นหนึ่งครั้ง
///
/// [task] คืนข้อความผล `null` = ไม่มีอะไรให้แจ้ง
/// sheet ยังเปิดอยู่ ผลขึ้นในแถวของมันเอง ถ้าปิดไปแล้วจึงแจ้งด้วยแถบลอย
Future<void> runAndReportOutsideSheet(
  BuildContext context,
  Future<String?> Function() task,
) async {
  // ต้องจับไว้ก่อนเริ่มงาน หลังจากนี้ context อาจใช้ไม่ได้แล้ว
  final sheet = ModalRoute.of(context);
  final messenger = ScaffoldMessenger.of(context);

  final message = await task();
  // isActive ไม่ใช่ mounted เพราะระหว่างอนิเมชันปิด widget ยังอยู่
  // แต่ผู้ใช้จากไปแล้ว ผลที่จบช่วงนั้นจะหายไป
  if (message == null || (sheet?.isActive ?? false)) return;
  showAppMessage(messenger, message);
}

/// แถบล่างของ sheet ที่ไม่มีอะไรให้บันทึก มีแค่ปุ่มปิด
class SheetCloseBar extends StatelessWidget {
  const SheetCloseBar({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return sheetBarTextScale(
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, 10, 18, sheetBarBottomInset(context)),
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(label),
          ),
        ),
      ),
    );
  }
}

/// ปุ่มลบสีแดงในแถบล่างของฟอร์มตอนแก้ไข
class SheetDeleteButton extends StatelessWidget {
  const SheetDeleteButton({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      button: true,
      label: 'ลบ',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: t.statusOverdueBg,
            border: Border.all(color: t.statusOverdueBorder),
            borderRadius: BorderRadius.circular(radiusButton),
          ),
          child: Icon(Icons.delete_outline_rounded, color: t.statusOverdueFg),
        ),
      ),
    );
  }
}

/// แถบล่างของ sheet: ปุ่มบันทึก และปุ่มลบเฉพาะตอนแก้ไข
class SheetSaveBar extends StatelessWidget {
  const SheetSaveBar({
    required this.label,
    required this.onSave,
    this.onDelete,
    this.onCancel,
    this.onDisabledTap,
    this.accent,
    super.key,
  });

  final String label;

  /// สีของชนิดบนปุ่มหลักของฟอร์มบนโครงใหม่ (ticket 04) ปุ่มสูงขึ้น
  /// และใช้ตัวอักษรหัวข้อ `null` = ปุ่มพื้นทึบ `solid` ของฟอร์มที่ยังไม่ย้าย
  final PaletteColor? accent;

  /// `null` = ยังบันทึกไม่ได้ (เช่น ชื่อยังว่าง)
  final VoidCallback? onSave;
  final VoidCallback? onDelete;

  /// `null` = ไม่มีปุ่มยกเลิก ปิดได้ด้วยการปัด sheet ลงอย่างเดียว
  final VoidCallback? onCancel;

  /// แตะปุ่มบันทึกตอนยังบันทึกไม่ได้ ให้ฟอร์มบอกว่าขาดอะไร ปุ่มยังดูเป็นปิดอยู่
  final VoidCallback? onDisabledTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final enabled = onSave != null;
    final fill = accent?.hex ?? t.solid;
    final ink = accent == null ? t.solidFg : t.inkOnAccent;
    final labelStyle = accent == null ? text.bodyLarge! : text.titleSmall!;

    return sheetBarTextScale(
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, 8, 18, sheetBarBottomInset(context)),
        child: Row(
          children: [
            if (onDelete case final delete?) ...[
              SheetDeleteButton(onTap: delete),
              const SizedBox(width: 10),
            ],
            if (onCancel != null) ...[
              Semantics(
                button: true,
                child: GestureDetector(
                  onTap: onCancel,
                  child: Container(
                    height: 54,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: t.surface,
                      border: Border.all(color: t.controlBorder),
                      borderRadius: BorderRadius.circular(radiusButton),
                    ),
                    child: Text(
                      'ยกเลิก',
                      style: Theme.of(
                        context,
                      ).textTheme.bodyLarge!.copyWith(color: t.ink2),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Semantics(
                button: true,
                enabled: enabled,
                child: GestureDetector(
                  onTap: onSave ?? onDisabledTap,
                  child: Container(
                    constraints: BoxConstraints(
                      minHeight: accent == null ? 0 : primaryButtonHeight,
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 15,
                      horizontal: 8,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: enabled ? fill : t.sunk,
                      borderRadius: BorderRadius.circular(radiusButton),
                    ),
                    // ถ้าขึ้นบรรทัดใหม่ แถบจะสูงจนฟอร์มล้นตอนคีย์บอร์ดเปิด
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: labelStyle.copyWith(
                          color: enabled ? ink : t.ink3,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
