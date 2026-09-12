import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/app_date_field.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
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
    super.key,
  });

  /// `null` = สร้างใหม่
  final Subscription? subscription;
  final ValueChanged<SubscriptionDraft> onSave;
  final VoidCallback? onDelete;

  @override
  State<SubscriptionFormSheet> createState() => _SubscriptionFormSheetState();
}

class _SubscriptionFormSheetState extends State<SubscriptionFormSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.subscription?.name ?? '',
  );
  late final TextEditingController _price = TextEditingController(
    text: '${widget.subscription?.price.round() ?? 0}',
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
  late DateTime _nextBillingDate =
      widget.subscription?.nextBillingDate ?? _defaultNextBillingDate();
  late bool _autoRenew = widget.subscription?.autoRenew ?? true;
  late SubscriptionStatus _status =
      widget.subscription?.status ?? SubscriptionStatus.active;

  /// วันตัดเงินรอบถัดไปตั้งต้นของบริการใหม่ — อีก 30 วันตามต้นแบบ
  ///
  /// บวกด้วย [DateTime.new] ไม่ใช่ `.add(Duration(days: 30))` เพราะแบบหลังบวก
  /// เป็นชั่วโมงจริง วันที่ข้ามช่วงเปลี่ยนเวลาออมแสงจะเพี้ยน (เหมือน
  /// `DayCubit.shiftDate`)
  static DateTime _defaultNextBillingDate() {
    final t = today();
    return DateTime(t.year, t.month, t.day + 30);
  }

  bool get _isEditing => widget.subscription != null;

  double get _priceValue => double.tryParse(_price.text) ?? 0;

  bool get _canSave => _name.text.trim().isNotEmpty;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _payment.dispose();
    _account.dispose();
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    widget.onSave((
      name: _name.text.trim(),
      category: _category,
      billingCycle: _billingCycle,
      price: _priceValue,
      nextBillingDate: _nextBillingDate,
      payment: _payment.text.trim(),
      account: _account.text.trim(),
      autoRenew: _autoRenew,
      note: _note.text.trim(),
      status: _status,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return SheetShell(
      title: _isEditing ? 'แก้ไข Subscription' : 'Subscription ใหม่',
      accent: subAccent,
      bottomBar: SheetSaveBar(
        label: _isEditing ? 'บันทึกการแก้ไข' : 'บันทึก',
        onSave: _canSave ? _submit : null,
        onDelete: widget.onDelete,
      ),
      children: [
        SheetField(
          label: 'ชื่อบริการ',
          child: TextField(
            controller: _name,
            autofocus: !_isEditing,
            onChanged: (_) => setState(() {}),
            // ตรงกับ withLength(max: 200) ของคอลัมน์ name
            maxLength: 200,
            decoration: const InputDecoration(
              hintText: 'เช่น สตรีมมิ่งหนัง',
              counterText: '',
            ),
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
          child: Row(
            children: [
              for (final cycle in BillingCycle.values) ...[
                if (cycle != BillingCycle.values.first)
                  const SizedBox(width: 8),
                Expanded(
                  child: _PillOption(
                    label: cycle.label,
                    selected: _billingCycle == cycle,
                    onTap: () => setState(() => _billingCycle = cycle),
                  ),
                ),
              ],
            ],
          ),
        ),
        SheetField(
          label: 'ราคา (บาท)',
          child: TextField(
            controller: _price,
            keyboardType: TextInputType.number,
            // ราคาติดลบพิมพ์ไม่ได้ตั้งแต่แป้นพิมพ์ ชั้น domain กันซ้ำอีกชั้น
            // เพราะกติกาข้อมูลห้ามอยู่แค่ใน widget
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(hintText: '0'),
          ),
        ),
        SheetField(
          label: 'วันตัดเงินรอบถัดไป',
          child: AppDateField(
            value: _nextBillingDate,
            onChanged: (value) => setState(() => _nextBillingDate = value!),
          ),
        ),
        SheetField(
          label: 'ช่องทางชำระเงิน',
          child: TextField(
            controller: _payment,
            decoration: const InputDecoration(
              hintText: 'เช่น บัตรเครดิต ••4242 / PromptPay',
            ),
          ),
        ),
        SheetField(
          label: 'บัญชี / อีเมลที่ผูกไว้',
          child: TextField(
            controller: _account,
            decoration: const InputDecoration(hintText: 'เช่น me@email.com'),
          ),
        ),
        _AutoRenewField(
          value: _autoRenew,
          onChanged: (value) => setState(() => _autoRenew = value),
        ),
        SheetField(
          label: 'หมายเหตุ / การแชร์ค่าบริการ',
          child: TextField(
            controller: _note,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'เช่น แชร์กับเพื่อน 4 คน, เตือนยกเลิกก่อนทดลองใช้หมด',
            ),
          ),
        ),
        SheetField(
          label: 'สถานะ',
          child: Row(
            children: [
              for (final status in SubscriptionStatus.values) ...[
                if (status != SubscriptionStatus.values.first)
                  const SizedBox(width: 8),
                Expanded(
                  child: _PillOption(
                    label: status.label,
                    selected: _status == status,
                    onTap: () => setState(() => _status = status),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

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

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: t.inset,
          borderRadius: BorderRadius.circular(radiusInput),
        ),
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
            padding: const EdgeInsets.symmetric(vertical: 11),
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
