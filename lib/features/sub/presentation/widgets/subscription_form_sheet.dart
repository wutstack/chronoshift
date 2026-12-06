import 'dart:async';

import 'package:chronoshifts/core/domain/name_rules.dart';
import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/utils/thai_money_format.dart';
import 'package:chronoshifts/core/widgets/app_date_field.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/choice_rail.dart';
import 'package:chronoshifts/features/sub/domain/billing_countdown.dart';
import 'package:chronoshifts/features/sub/domain/billing_schedule.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/service_icon_fill.dart';
import 'package:chronoshifts/features/sub/domain/subscription_summary.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/category_picker.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/service_icon_picker.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/service_icon_tile.dart';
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

  /// key ของ `serviceIconCatalog` หรือ `null` = ตัวอักษรตัวแรกของชื่อ
  String? icon,
});

/// ฟอร์มสร้าง/แก้ไขบริการบนโครงฟอร์มร่วม (artboard "เพิ่ม Subscription")
///
/// ไม่รู้จัก cubit หรือฐานข้อมูล เหมือนฟอร์มโปรเจกต์/งาน/นัดหมาย — ไม่มีช่อง
/// เลือกสกุลเงินตามต้นแบบ เพราะ v1 เก็บบาทอย่างเดียว (`docs/spec-v1.md`)
/// ไอคอนข้างช่องชื่อแตะเพื่อเปิดตัวเลือกไอคอน และพิมพ์ชื่อที่ตรง catalog แล้ว
/// ฟอร์มใส่ไอคอนกับหมวดให้เองตามกติกาใน [ServiceIconFill]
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

  /// ไอคอนกับหมวดหมู่ พร้อมที่มาว่าผู้ใช้เลือกเองหรือแอปใส่ให้จากชื่อ
  late ServiceIconFill _fill = switch (widget.subscription) {
    final subscription? => ServiceIconFill.edit(subscription),
    null => ServiceIconFill.create(),
  };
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

  void _rename(String name) {
    setState(() {
      _nameTouched = true;
      _fill = _fill.renamed(name);
    });
  }

  void _clearName() {
    _name.clear();
    _rename('');
    _nameFocus.requestFocus();
  }

  Future<void> _pickIcon() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final choice = await showServiceIconPicker(
      context,
      name: _name.text,
      category: _fill.category,
      selected: _fill.icon,
    );
    if (choice == null || !mounted) return;
    setState(() => _fill = _fill.pickIcon(choice.icon));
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
      category: _fill.category,
      billingCycle: _billingCycle,
      price: _priceValue,
      nextBillingDate: _nextBillingDateToSave,
      payment: _payment.text.trim(),
      account: _account.text.trim(),
      autoRenew: _autoRenew,
      note: _note.text.trim(),
      status: _status,
      icon: _fill.icon,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final fieldStyle = text.bodyMedium;
    final priceStyle = text.titleLarge!;

    return Theme(
      data: sheetFieldTheme(context, accent: subAccent),
      child: SheetShell(
        title: _isEditing ? 'แก้ไข Subscription' : 'Subscription ใหม่',
        accent: subAccent,
        icon: Lens.sub.icon,
        closable: true,
        onClose: widget.onCancel,
        bottomBar: SheetSaveBar(
          label: _isEditing ? 'บันทึกการแก้ไข' : 'บันทึก',
          accent: subAccent,
          onSave: _canSave ? _submit : null,
          onDisabledTap: _revealErrors,
          onDelete: widget.onDelete == null
              ? null
              : () => unawaited(_confirmDelete()),
        ),
        children: [
          SheetField(
            label: 'ชื่อบริการ',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _IconButton(
                      name: _name.text,
                      category: _fill.category,
                      icon: _fill.icon,
                      onTap: () => unawaited(_pickIcon()),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SheetNameField(
                        controller: _name,
                        focusNode: _nameFocus,
                        autofocus: !_isEditing,
                        hintText: 'เช่น สตรีมมิ่งหนัง',
                        maxLength: subscriptionNameMaxLength,
                        errorText: _nameError,
                        clearLabel: 'ล้างชื่อบริการ',
                        onChanged: _rename,
                        onClear: _clearName,
                      ),
                    ),
                  ],
                ),
                _AutoFillNote(fill: _fill),
              ],
            ),
          ),
          SheetField(
            label: 'ราคา (บาท)',
            hint: _monthlyHint,
            child: TextField(
              controller: _price,
              style: priceStyle,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textInputAction: TextInputAction.next,
              onTapOutside: dismissKeyboardOnTapOutside,
              onChanged: (_) => setState(() {}),
              // ราคาติดลบพิมพ์ไม่ได้ตั้งแต่แป้นพิมพ์ ชั้น domain กันซ้ำอีกชั้น
              // เพราะกติกาข้อมูลห้ามอยู่แค่ใน widget
              inputFormatters: [_PriceInputFormatter()],
              decoration: InputDecoration(
                hintText: '0',
                hintStyle: priceStyle.copyWith(color: t.ink2),
                // "฿" อยู่หน้าช่องตลอด ไม่ใช่เฉพาะตอนโฟกัสแบบ prefixText
                // ป้าย "ราคา (บาท)" บอก screen reader แล้ว
                prefixIcon: ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: 14,
                      end: 6,
                    ),
                    child: Text(
                      '฿',
                      style: priceStyle.copyWith(
                        color: t.accentInk(subAccent),
                      ),
                    ),
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(),
              ),
            ),
          ),
          SheetField(
            label: 'รอบบิล',
            child: ChoiceRail<BillingCycle>(
              values: BillingCycle.values,
              selected: _billingCycle,
              labelOf: (cycle) => cycle.label,
              accent: subAccent,
              onSelect: (cycle) => setState(() => _billingCycle = cycle),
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
            label: 'หมวดหมู่',
            child: CategoryPicker(
              selected: _fill.category,
              onSelect: (value) =>
                  setState(() => _fill = _fill.pickCategory(value)),
            ),
          ),
          _AutoRenewField(
            value: _autoRenew,
            onChanged: (value) => setState(() => _autoRenew = value),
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
          SheetLongTextField(
            controller: _note,
            label: 'หมายเหตุ / การแชร์ค่าบริการ',
            hintText: 'เช่น แชร์กับเพื่อน 4 คน, เตือนยกเลิกก่อนทดลองใช้หมด',
            clearLabel: 'ล้างหมายเหตุ',
            minLines: 2,
          ),
          // ภาพไม่มีช่องสถานะ แต่เป็นทางเดียวที่ย้ายบริการไปหมวดยกเลิกแล้ว
          SheetField(
            label: 'สถานะ',
            child: ChoiceRail<SubscriptionStatus>(
              values: SubscriptionStatus.values,
              selected: _status,
              labelOf: (status) => status.label,
              accent: subAccent,
              onSelect: (status) => setState(() => _status = status),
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
        padding: const EdgeInsets.only(bottom: 20),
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
              padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      spacing: 2,
                      children: [
                        Text('ต่ออายุอัตโนมัติ', style: text.bodyLarge),
                        Text(
                          value
                              ? 'จะถูกตัดเงินอัตโนมัติเมื่อครบรอบ'
                              : 'จะไม่ต่อให้อัตโนมัติ',
                          style: text.bodySmall!.copyWith(color: t.ink2),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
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

/// ไอคอนบริการตัวใหญ่ข้างช่องชื่อ แตะเพื่อเปิดตัวเลือกไอคอน
class _IconButton extends StatelessWidget {
  const _IconButton({
    required this.name,
    required this.category,
    required this.icon,
    required this.onTap,
  });

  final String name;
  final SubCategory category;
  final String? icon;
  final VoidCallback onTap;

  static const _badge = 26.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      button: true,
      label: 'เปลี่ยนไอคอน ตอนนี้เป็น ${serviceIconLabel(icon)}',
      child: GestureDetector(
        onTap: () {
          hapticSelect(context);
          onTap();
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            ServiceIconTile(
              name: name,
              category: category,
              icon: icon,
              size: ServiceIconTile.large,
            ),
            // บอกว่าแตะเปลี่ยนได้ ไม่ใช่รูปเฉย ๆ
            Positioned(
              right: -6,
              bottom: -6,
              child: ExcludeSemantics(
                child: Container(
                  width: _badge,
                  height: _badge,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: t.solid,
                    border: Border.all(color: t.surface, width: 3),
                  ),
                  child: Icon(Icons.edit_rounded, size: 12, color: t.solidFg),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// บรรทัดใต้ช่องชื่อที่บอกว่าแอปใส่ไอคอนหรือหมวดหมู่ให้เองจากชื่อ
class _AutoFillNote extends StatelessWidget {
  const _AutoFillNote({required this.fill});

  final ServiceIconFill fill;

  @override
  Widget build(BuildContext context) {
    final service = fill.filledFrom;
    if (service == null) return const SizedBox.shrink();
    final t = context.tokens;
    final what = switch ((fill.filledIcon, fill.filledCategory)) {
      (true, true) => 'ไอคอนและหมวดหมู่',
      (true, false) => 'ไอคอน',
      _ => 'หมวดหมู่',
    };

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              Icons.check_rounded,
              size: 14,
              color: t.accentInk(subAccent),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            // คนใช้ screen reader ไม่เห็นไอคอนเปลี่ยน ต้องได้ยินตอนที่แอปใส่ให้
            child: Semantics(
              liveRegion: true,
              child: Text(
                'ชื่อตรงกับ ${service.name} แอปใส่$whatให้เอง',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall!.copyWith(color: t.ink2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
