import 'dart:async';

import 'package:chronoshifts/core/domain/name_rules.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/utils/thai_money_format.dart';
import 'package:chronoshifts/core/widgets/app_date_field.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/sub/domain/billing_countdown.dart';
import 'package:chronoshifts/features/sub/domain/billing_schedule.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/subscription_summary.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/category_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// ค่าที่ฟอร์มส่งกลับตอนกดบันทึก
typedef SubscriptionDraft = ({
  String name,
  SubCategory category,
  BillingCycle billingCycle,
  double price,
  DateTime nextBillingDate,
  String payment,
  String account,
  bool autoRenew,
  String note,
  SubscriptionStatus status,
});

/// ฟอร์มสร้าง/แก้ไขบริการ
///
/// ไม่รู้จัก cubit หรือฐานข้อมูล เหมือนฟอร์มโปรเจกต์/งาน/นัดหมาย — ไม่มีช่อง
/// เลือกสกุลเงินตามต้นแบบ เพราะ v1 เก็บบาทอย่างเดียว (`docs/spec-v1.md`)
class SubscriptionFormSheet extends StatefulWidget {
  const SubscriptionFormSheet({
    required this.onSave,
    this.subscription,
    this.onDelete,
    this.onCancel,
    super.key,
  });

  /// `null` = สร้างใหม่
  final Subscription? subscription;
  final ValueChanged<SubscriptionDraft> onSave;

  /// เรียกหลังผู้ใช้ยืนยันแล้วเท่านั้น
  final VoidCallback? onDelete;
  final VoidCallback? onCancel;

  @override
  State<SubscriptionFormSheet> createState() => _SubscriptionFormSheetState();
}

class _SubscriptionFormSheetState extends State<SubscriptionFormSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.subscription?.name ?? '',
  );
  late final TextEditingController _price = TextEditingController(
    text: _initialPrice(),
  );
  late final TextEditingController _payment = TextEditingController(
    text: widget.subscription?.payment ?? '',
  );
  late final TextEditingController _account = TextEditingController(
    text: widget.subscription?.account ?? '',
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.subscription?.note ?? '',
  );

  late SubCategory _category =
      widget.subscription?.category ?? SubCategory.entertain;
  late BillingCycle _billingCycle =
      widget.subscription?.billingCycle ?? BillingCycle.monthly;
  /// วันที่ที่ช่องวันที่ขึ้นตอนเปิดฟอร์ม — ใช้ดูว่าผู้ใช้แก้วันที่หรือไม่
  late final DateTime _openedNextBillingDate = _initialNextBillingDate();
  late DateTime _nextBillingDate = _openedNextBillingDate;
  // บริการใหม่ปิดต่ออายุไว้ก่อน ต่างจากต้นแบบ — ผู้ใช้ต้องตั้งใจเปิดเอง
  // (เจ้าของงานขอ 2026-12-05)
  late bool _autoRenew = widget.subscription?.autoRenew ?? false;
  late SubscriptionStatus _status =
      widget.subscription?.status ?? SubscriptionStatus.active;
  final _nameFocus = FocusNode();

  /// ฟอร์มที่เพิ่งเปิดยังไม่ควรแดง รอให้ผู้ใช้แตะต้องช่องชื่อหรือกดบันทึกก่อน
  bool _nameTouched = false;
  bool _submitAttempted = false;

  /// บริการใหม่เริ่มว่าง ไม่ต้องลบ 0 ก่อนพิมพ์ ส่วนของเดิมต้องแสดงเต็มจำนวน
  /// ถ้าปัดเศษตรงนี้ แค่เปิดแล้วกดบันทึกราคาจริงก็เปลี่ยนไปเงียบ ๆ
  String _initialPrice() {
    final price = widget.subscription?.price;
    return price == null ? '' : priceInputText(price);
  }

  /// วันตัดเงินรอบถัดไปตั้งต้นของบริการใหม่ — อีก 30 วันตามต้นแบบ
  ///
  /// บวกด้วย [DateTime.new] ไม่ใช่ `.add(Duration(days: 30))` เพราะแบบหลังบวก
  /// เป็นชั่วโมงจริง วันที่ข้ามช่วงเปลี่ยนเวลาออมแสงจะเพี้ยน (เหมือน
  /// `DayCubit.shiftDate`)
  static DateTime _defaultNextBillingDate() {
    final t = today();
    return DateTime(t.year, t.month, t.day + 30);
  }

  /// บริการเดิมขึ้นรอบถัดไปที่เลื่อนแล้ว ตรงกับการ์ด ไม่ใช่รอบเก่าที่ผ่านไป
  ///
  /// รายวันขึ้นวันที่ที่บันทึกไว้ เพราะช่องนี้ของรายวันคือวันเริ่มตัดเงิน
  DateTime _initialNextBillingDate() {
    final subscription = widget.subscription;
    if (subscription == null) return _defaultNextBillingDate();
    if (subscription.billingCycle == BillingCycle.daily) {
      return subscription.nextBillingDate;
    }
    return nextBillingDateOf(subscription, today: today());
  }

  /// วันที่ที่จะบันทึก
  ///
  /// ผู้ใช้ไม่ได้แก้วันที่ และชุดรอบบิลยังเหมือนเดิม (ต่ออัตโนมัติทั้งก่อนและ
  /// หลัง รอบบิลเดิม) เก็บวันตั้งต้นเดิมไว้ ถ้าเก็บวันที่บนจอที่เลื่อนแล้ว
  /// รอบที่ตรงกับวันที่ 29–31 จะเพี้ยนถาวรหลังผ่านเดือนสั้น
  /// (31 ม.ค. → เก็บ 28 ก.พ. → รอบต่อไป 28 มี.ค.)
  DateTime get _nextBillingDateToSave {
    final original = widget.subscription;
    final sameSchedule =
        original != null &&
        _nextBillingDate == _openedNextBillingDate &&
        original.billingCycle == _billingCycle &&
        renewsAutomatically(
          autoRenew: original.autoRenew,
          status: original.status,
        ) &&
        renewsAutomatically(autoRenew: _autoRenew, status: _status);
    return sameSchedule ? original.nextBillingDate : _nextBillingDate;
  }

  /// จำนวนวันถึงรอบถัดไปตามค่าในฟอร์มตอนนี้ — กติกาเดียวกับการ์ด
  String get _billingCountdown {
    final now = today();
    return billingCountdownLabel(
      daysUntilNextBilling(
        upcomingBillingDate(
          saved: _nextBillingDate,
          cycle: _billingCycle,
          autoRenew: _autoRenew,
          status: _status,
          today: now,
        ),
        today: now,
      ),
    );
  }

  bool get _isEditing => widget.subscription != null;

  double get _priceValue => parsePriceInput(_price.text);

  NameError? get _nameRule =>
      validateName(_name.text, maxLength: subscriptionNameMaxLength);

  String? get _nameError => switch (_nameRule) {
    NameError.tooLong =>
      'ชื่อบริการยาวเกิน $subscriptionNameMaxLength ตัวอักษร',
    NameError.empty when _nameTouched || _submitAttempted =>
      'ใส่ชื่อบริการก่อนบันทึก',
    _ => null,
  };

  bool get _canSave => _nameRule == null;

  /// บอกยอดเฉลี่ยเฉพาะรอบที่คิดในใจยาก รายเดือนก็คือตัวเลขที่เพิ่งพิมพ์
  String? get _monthlyHint {
    if (_billingCycle == BillingCycle.monthly || _priceValue <= 0) return null;
    final average = monthlyAverageOf(_billingCycle, _priceValue);
    return 'เฉลี่ย ${formatBaht(average)}/เดือน';
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _payment.dispose();
    _account.dispose();
    _note.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  /// แตะบันทึกตอนยังบันทึกไม่ได้ — บอกว่าขาดอะไรแล้วพาไปช่องนั้น
  void _revealErrors() {
    setState(() => _submitAttempted = true);
    _nameFocus.requestFocus();
  }

  void _clearName() {
    setState(() {
      _name.clear();
      _nameTouched = true;
    });
    _nameFocus.requestFocus();
  }

  Future<void> _confirmDelete() async {
    final confirmed = await confirmSheetDelete(
      context,
      title: 'ลบ Subscription นี้?',
      message: 'บริการนี้จะหายไปจากรายการและยอดสรุป',
      confirmLabel: 'ลบ Subscription',
    );
    if (confirmed && mounted) widget.onDelete?.call();
  }

  void _submit() {
    widget.onSave((
      name: _name.text.trim(),
      category: _category,
      billingCycle: _billingCycle,
      price: _priceValue,
      nextBillingDate: _nextBillingDateToSave,
      payment: _payment.text.trim(),
      account: _account.text.trim(),
      autoRenew: _autoRenew,
      note: _note.text.trim(),
      status: _status,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final fieldStyle = Theme.of(context).textTheme.bodyMedium;

    return Theme(
      data: sheetFieldTheme(context, accent: subAccent),
      child: SheetShell(
        title: _isEditing ? 'แก้ไข Subscription' : 'Subscription ใหม่',
        accent: subAccent,
        bottomBar: SheetSaveBar(
          label: _isEditing ? 'บันทึกการแก้ไข' : 'บันทึก',
          onSave: _canSave ? _submit : null,
          onDisabledTap: _revealErrors,
          onCancel: widget.onCancel,
          onDelete: widget.onDelete == null
              ? null
              : () => unawaited(_confirmDelete()),
        ),
        children: [
          SheetField(
            label: 'ชื่อบริการ',
            child: SheetNameField(
              controller: _name,
              focusNode: _nameFocus,
              autofocus: !_isEditing,
              hintText: 'เช่น สตรีมมิ่งหนัง',
              maxLength: subscriptionNameMaxLength,
              errorText: _nameError,
              clearLabel: 'ล้างชื่อบริการ',
              onChanged: (_) => setState(() => _nameTouched = true),
              onClear: _clearName,
            ),
          ),
          SheetField(
            label: 'หมวดหมู่',
            child: CategoryPicker(
              selected: _category,
              onSelect: (value) => setState(() => _category = value),
            ),
          ),
          SheetField(
            label: 'รอบบิล',
            child: _PillGroup(
              options: [
                for (final cycle in BillingCycle.values)
                  _PillOption(
                    label: cycle.label,
                    selected: _billingCycle == cycle,
                    onTap: () => setState(() => _billingCycle = cycle),
                  ),
              ],
            ),
          ),
          SheetField(
            label: 'ราคา (บาท)',
            hint: _monthlyHint,
            child: TextField(
              controller: _price,
              style: fieldStyle,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textInputAction: TextInputAction.next,
              onTapOutside: dismissKeyboardOnTapOutside,
              onChanged: (_) => setState(() {}),
              // ราคาติดลบพิมพ์ไม่ได้ตั้งแต่แป้นพิมพ์ ชั้น domain กันซ้ำอีกชั้น
              // เพราะกติกาข้อมูลห้ามอยู่แค่ใน widget
              inputFormatters: [_PriceInputFormatter()],
              decoration: const InputDecoration(hintText: '0'),
            ),
          ),
          SheetField(
            // รายวันตัดทุกวัน วันที่ในช่องนี้จึงเป็นวันเริ่ม ไม่ใช่รอบถัดไป
            label: _billingCycle == BillingCycle.daily
                ? 'เริ่มตัดเงินตั้งแต่'
                : 'วันตัดเงินรอบถัดไป',
            hint: _billingCountdown,
            child: AppDateField(
              value: _nextBillingDate,
              pickerTitle: 'วันตัดเงิน',
              accent: subAccent,
              onChanged: (value) => setState(() => _nextBillingDate = value!),
            ),
          ),
          SheetField(
            label: 'ช่องทางชำระเงิน',
            hint: 'ไม่บังคับ',
            child: TextField(
              controller: _payment,
              style: fieldStyle,
              textInputAction: TextInputAction.next,
              onTapOutside: dismissKeyboardOnTapOutside,
              decoration: const InputDecoration(
                hintText: 'เช่น บัตรเครดิต ••4242 / PromptPay',
              ),
            ),
          ),
          SheetField(
            label: 'บัญชี / อีเมลที่ผูกไว้',
            hint: 'ไม่บังคับ',
            child: TextField(
              controller: _account,
              style: fieldStyle,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              textInputAction: TextInputAction.next,
              onTapOutside: dismissKeyboardOnTapOutside,
              decoration: const InputDecoration(hintText: 'เช่น me@email.com'),
            ),
          ),
          _AutoRenewField(
            value: _autoRenew,
            onChanged: (value) => setState(() => _autoRenew = value),
          ),
          SheetLongTextField(
            controller: _note,
            label: 'หมายเหตุ / การแชร์ค่าบริการ',
            hintText: 'เช่น แชร์กับเพื่อน 4 คน, เตือนยกเลิกก่อนทดลองใช้หมด',
            clearLabel: 'ล้างหมายเหตุ',
            minLines: 2,
          ),
          SheetField(
            label: 'สถานะ',
            child: _PillGroup(
              options: [
                for (final status in SubscriptionStatus.values)
                  _PillOption(
                    label: status.label,
                    selected: _status == status,
                    onTap: () => setState(() => _status = status),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// ตัวเลขทศนิยมไม่เกินสองตำแหน่ง ระหว่างพิมพ์ยังเป็น "12." ได้
final _priceFormat = RegExp(r'^\d*\.?\d{0,2}$');

/// ช่องราคา: รับแต่ตัวเลขกับจุด ทศนิยมไม่เกินสองตำแหน่ง และใส่ตัวคั่นหลักพัน
/// ให้ระหว่างพิมพ์
///
/// กรองรายตัวอักษรก่อนแล้วค่อยตรวจรูปแบบ ไม่ใช้
/// `FilteringTextInputFormatter.allow` กับ regex ทั้งก้อน เพราะ `-15` จะกลาย
/// เป็นค่าว่างแทน `15` (docs/troubleshooting/subscription-price-rounded-on-edit.md)
class _PriceInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var text = newValue.text;
    var cursor = newValue.selection.isValid
        ? newValue.selection.extentOffset
        : text.length;

    // ลูกน้ำเป็นของที่แอปใส่ให้ ลบมันทิ้งอย่างเดียวมันจะกลับมาที่เดิมและดู
    // เหมือนปุ่มลบไม่ทำงาน จึงลบตัวเลขที่ติดกันแทน
    final removed = _removedCommaAt(oldValue.text, text);
    if (removed != null) {
      final backspace = oldValue.selection.extentOffset == removed + 1;
      final digit = backspace ? removed - 1 : removed;
      if (digit >= 0 && digit < text.length) {
        text = text.replaceRange(digit, digit + 1, '');
        cursor = digit;
      }
    }

    final digits = StringBuffer();
    var digitsBeforeCursor = 0;
    for (var i = 0; i < text.length; i++) {
      final char = text[i];
      if (!_priceChar.hasMatch(char)) continue;
      digits.write(char);
      if (i < cursor) digitsBeforeCursor++;
    }
    if (!_priceFormat.hasMatch(digits.toString())) return oldValue;

    final grouped = groupThousands(digits.toString());
    // เคอร์เซอร์ตามตัวเลขตัวเดิม ไม่ใช่ตำแหน่งตัวอักษรเดิม ที่ลูกน้ำขยับไปแล้ว
    var offset = 0;
    for (var seen = 0; seen < digitsBeforeCursor; offset++) {
      if (grouped[offset] != ',') seen++;
    }
    return TextEditingValue(
      text: grouped,
      selection: TextSelection.collapsed(offset: offset),
    );
  }

  /// ตำแหน่งลูกน้ำที่หายไป ถ้าการแก้ครั้งนี้ลบลูกน้ำตัวเดียวและไม่แตะอย่างอื่น
  static int? _removedCommaAt(String before, String after) {
    if (before.length != after.length + 1) return null;
    var i = 0;
    while (i < after.length && before[i] == after[i]) {
      i++;
    }
    final onlyComma =
        before[i] == ',' && before.substring(i + 1) == after.substring(i);
    return onlyComma ? i : null;
  }
}

final _priceChar = RegExp(r'[\d.]');

/// แถวสลับ "ต่ออายุอัตโนมัติ" — ไม่ใช้ [SheetField] เพราะมีป้ายกำกับของตัวเอง
/// อยู่แล้วเหมือน `_TravelField` ของฟอร์มนัดหมาย
class _AutoRenewField extends StatelessWidget {
  const _AutoRenewField({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;

    // สวิตช์ต้องถูกอ่านพร้อมชื่อของมัน ไม่งั้นได้ยินแค่ "สวิตช์ เปิด"
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Material(
          color: t.inset,
          borderRadius: BorderRadius.circular(radiusInput),
          clipBehavior: Clip.antiAlias,
          // แตะตรงไหนของแถวก็สลับ ไม่ใช่แค่ที่ตัวสวิตช์ — ฟอร์มเป็นที่เดียว
          // ที่สลับต่ออายุได้แล้ว (pop-bento ticket 09) action ของ screen
          // reader ยังมาจากสวิตช์ตัวเดียว
          // (docs/troubleshooting/settings-switch-row-label-not-tappable.md)
          child: InkWell(
            excludeFromSemantics: true,
            onTap: () => onChanged(!value),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                children: [
                  Icon(Icons.autorenew_rounded, size: 18, color: t.ink2),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('ต่ออายุอัตโนมัติ', style: text.bodyMedium),
                        Text(
                          value
                              ? 'จะถูกตัดเงินอัตโนมัติเมื่อครบรอบ'
                              : 'จะไม่ต่อให้อัตโนมัติ',
                          style: text.labelSmall!.copyWith(color: t.ink2),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: value,
                    activeThumbColor: subAccent.hex,
                    onChanged: onChanged,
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

/// ปุ่มเลือกวางแถวเดียวเมื่อพอ ถ้าไม่พอเรียงลงมา
///
/// ถ้าฝืนวางแถวเดียว ชื่อปุ่มจะหักเป็น "ราย/เดือน" และ "กำลังใช้/งาน"
class _PillGroup extends StatelessWidget {
  const _PillGroup({required this.options});

  final List<_PillOption> options;

  /// ระยะขอบซ้ายขวารวมเส้นขอบของปุ่ม
  static const _chrome = 15.0;
  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium!;
    return LayoutBuilder(
      builder: (context, constraints) {
        final perOption =
            (constraints.maxWidth - _gap * (options.length - 1)) /
            options.length;
        final fits = options.every(
          (option) =>
              singleLineWidth(context, option.label, style) + _chrome <=
              perOption,
        );
        if (!fits) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: _gap,
            children: options,
          );
        }
        return Row(
          spacing: _gap,
          children: [for (final option in options) Expanded(child: option)],
        );
      },
    );
  }
}

/// ปุ่มเลือกหนึ่งใน Segmented control (รอบบิล / สถานะ)
class _PillOption extends StatelessWidget {
  const _PillOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final foreground = selected ? t.inkOf(subAccent) : t.ink2;

    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: MinTapTarget(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? t.surfaceOf(subAccent) : t.surface,
              border: Border.all(
                color: selected ? subAccent.hex : t.controlBorder,
                width: 1.5,
              ),
              borderRadius: BorderRadius.circular(radiusInput),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium!.copyWith(color: foreground),
            ),
          ),
        ),
      ),
    );
  }
}
