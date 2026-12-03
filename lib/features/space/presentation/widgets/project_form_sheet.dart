import 'dart:async';

import 'package:chronoshifts/core/domain/date_range.dart';
import 'package:chronoshifts/core/domain/name_rules.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/app_date_field.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_color_picker.dart';
import 'package:flutter/material.dart';

/// ค่าที่ฟอร์มส่งกลับตอนกดบันทึก
typedef ProjectDraft = ({
  String name,
  String color,
  DateTime? startDate,
  DateTime? endDate,
});

/// ฟอร์มสร้าง/แก้ไขโปรเจกต์
///
/// ตัวฟอร์มไม่รู้จัก cubit หรือฐานข้อมูล รับค่าเข้า ส่งค่าออกทาง callback
/// ทำให้เทสต์ได้โดยไม่ต้องตั้ง provider
class ProjectFormSheet extends StatefulWidget {
  const ProjectFormSheet({
    required this.onSave,
    this.project,
    this.onDelete,
    this.onCancel,
    super.key,
  });

  /// `null` = สร้างใหม่
  final Project? project;
  final ValueChanged<ProjectDraft> onSave;

  /// เรียกหลังผู้ใช้ยืนยันแล้วเท่านั้น
  final VoidCallback? onDelete;
  final VoidCallback? onCancel;

  @override
  State<ProjectFormSheet> createState() => _ProjectFormSheetState();
}

class _ProjectFormSheetState extends State<ProjectFormSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.project?.name ?? '',
  );
  final _nameFocus = FocusNode();

  late String _color = _initialColor(widget.project?.color);
  late DateTime? _start = widget.project?.startDate;
  late DateTime? _end = widget.project?.endDate;

  /// ฟอร์มที่เพิ่งเปิดยังไม่ควรแดง รอให้ผู้ใช้แตะต้องช่องชื่อหรือกดบันทึกก่อน
  bool _nameTouched = false;
  bool _submitAttempted = false;

  /// ค่าที่อ่านไม่ออก เช่น `#ZZZZZZ` จากบั๊กเก่า ถูกวาดเป็นสีเทาของกล่องเข้า
  /// ตั้งต้นเป็นสีแรกแทน บันทึกครั้งถัดไปข้อมูลที่เสียจะหายเอง
  static String _initialColor(String? stored) {
    final isKnown =
        stored != null &&
        (isCustomColor(stored) || projectColors.any((c) => c.id == stored));
    return isKnown ? stored : projectColors.first.id;
  }

  bool get _isEditing => widget.project != null;

  DateRangeError? get _rangeError => validateDateRange(_start, _end);

  NameError? get _nameRule =>
      validateName(_name.text, maxLength: projectNameMaxLength);

  String? get _nameError => switch (_nameRule) {
    NameError.tooLong => 'ชื่อยาวเกิน $projectNameMaxLength ตัวอักษร',
    NameError.empty when _nameTouched || _submitAttempted =>
      'ใส่ชื่อโปรเจกต์ก่อนบันทึก',
    _ => null,
  };

  bool get _canSave => _nameRule == null && _rangeError == null;

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  /// แตะบันทึกตอนยังบันทึกไม่ได้ — บอกว่าขาดอะไรแล้วพาไปช่องนั้น
  void _revealErrors() {
    setState(() => _submitAttempted = true);
    if (_nameRule != null) _nameFocus.requestFocus();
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
      title: 'ลบโปรเจกต์นี้?',
      message: 'งานจะย้ายไปกล่องเข้า ส่วนนัดหมายยังอยู่แต่ไม่สังกัดโปรเจกต์',
      confirmLabel: 'ลบโปรเจกต์',
    );
    if (confirmed && mounted) widget.onDelete?.call();
  }

  void _submit() {
    widget.onSave((
      name: _name.text.trim(),
      color: _color,
      startDate: _start,
      endDate: _end,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final color = paletteColorOf(_color);

    return Theme(
      data: sheetFieldTheme(context),
      child: SheetShell(
        title: _isEditing ? 'แก้ไขโปรเจกต์' : 'โปรเจกต์ใหม่',
        accent: spaceAccent,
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
          _ProjectPreview(
            name: _name.text.trim(),
            color: color,
            range: thaiRange(_start, _end),
          ),
          SheetField(
            label: 'ชื่อโปรเจกต์',
            child: SheetNameField(
              controller: _name,
              focusNode: _nameFocus,
              autofocus: !_isEditing,
              hintText: 'เช่น รีแบรนด์เว็บไซต์',
              maxLength: projectNameMaxLength,
              errorText: _nameError,
              clearLabel: 'ล้างชื่อ',
              onChanged: (_) => setState(() => _nameTouched = true),
              onClear: _clearName,
            ),
          ),
          SheetField(
            label: 'สี',
            hint: color.name,
            child: ProjectColorPicker(
              value: _color,
              onChanged: (value) => setState(() => _color = value),
            ),
          ),
          AppDateRangeFields(
            start: _start,
            end: _end,
            onStartChanged: (value) => setState(() => _start = value),
            onEndChanged: (value) => setState(() => _end = value),
          ),
          if (_rangeError != null)
            const SheetError('วันจบต้องไม่มาก่อนวันเริ่ม'),
        ],
      ),
    );
  }
}

/// ตัวอย่างโปรเจกต์ที่กำลังกรอก เห็นสีกับชื่อที่จะได้จริงโดยไม่ต้องบันทึกก่อน
class _ProjectPreview extends StatelessWidget {
  const _ProjectPreview({
    required this.name,
    required this.color,
    required this.range,
  });

  final String name;
  final PaletteColor color;
  final String? range;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;

    // ข้อมูลซ้ำกับช่องกรอกด้านล่าง screen reader ไม่ต้องอ่านอีกรอบ
    return ExcludeSemantics(
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: t.surfaceOf(color),
          borderRadius: BorderRadius.circular(radiusCard),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.hex,
                borderRadius: BorderRadius.circular(radiusInput),
              ),
              child: Icon(
                Icons.folder_rounded,
                size: 20,
                color: t.inkOnFill(color.hex),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name.isEmpty ? 'โปรเจกต์ของคุณ' : name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyLarge!.copyWith(color: t.inkOf(color)),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    range ?? 'ยังไม่กำหนดวันที่',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall!.copyWith(color: t.ink2),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
