import 'dart:async';

import 'package:chronoshifts/core/domain/date_range.dart';
import 'package:chronoshifts/core/domain/name_rules.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/app_date_field.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/task_grouping.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_color_picker.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_group_card.dart';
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

  /// ปุ่มปิดบนหัวฟอร์ม `null` = ปิดด้วย Navigator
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

  /// โปรเจกต์ตามที่กรอกอยู่ ให้การ์ดตัวอย่างวาดเหมือนของจริง
  Project get _draft {
    final name = _name.text.trim();
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    return Project(
      id: widget.project?.id ?? '',
      name: name.isEmpty ? 'โปรเจกต์ของคุณ' : name,
      color: _color,
      createdAt: widget.project?.createdAt ?? epoch,
      updatedAt: widget.project?.updatedAt ?? epoch,
      startDate: _start,
      endDate: _end,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: sheetFieldTheme(context),
      child: SheetShell(
        title: _isEditing ? 'แก้ไขโปรเจกต์' : 'โปรเจกต์ใหม่',
        accent: spaceAccent,
        icon: Icons.folder_outlined,
        closable: true,
        onClose: widget.onCancel,
        bottomBar: SheetSaveBar(
          label: _isEditing ? 'บันทึกการแก้ไข' : 'สร้างโปรเจกต์',
          accent: spaceAccent,
          onSave: _canSave ? _submit : null,
          onDisabledTap: _revealErrors,
          onDelete: widget.onDelete == null
              ? null
              : () => unawaited(_confirmDelete()),
        ),
        children: [
          _ProjectPreview(project: _draft),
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
            child: ProjectColorPicker(
              value: _color,
              onChanged: (value) => setState(() => _color = value),
            ),
          ),
          AppDateRangeFields(
            start: _start,
            end: _end,
            pickerTitle: 'วันที่ของโปรเจกต์',
            onChanged: (value) => setState(() {
              _start = value.start;
              _end = value.end;
            }),
          ),
          if (_rangeError != null)
            const SheetError('วันจบต้องไม่มาก่อนวันเริ่ม'),
        ],
      ),
    );
  }
}

/// การ์ดตัวอย่างใน Space: หัวการ์ดโปรเจกต์ตัวจริงที่ใส่ชื่อ สี และช่วงวันที่ที่
/// กำลังกรอก เห็นหน้าตาที่จะได้โดยไม่ต้องบันทึกก่อน
class _ProjectPreview extends StatelessWidget {
  const _ProjectPreview({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    // ข้อมูลซ้ำกับช่องกรอกด้านล่าง screen reader ไม่ต้องอ่านอีกรอบ
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'ตัวอย่างใน Space',
              style: Theme.of(context).textTheme.bodySmall!.copyWith(
                color: t.ink2,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            // sheet เป็นพื้นการ์ดอยู่แล้ว การ์ดตัวอย่างจึงใช้พื้นของจอ
            // กับเส้นขอบให้แยกจาก sheet ได้ ตาม artboard "เพิ่มโปรเจกต์"
            DecoratedBox(
              decoration: BoxDecoration(
                color: t.bg,
                border: Border.all(color: t.lineSoft),
                borderRadius: BorderRadius.circular(radiusTile),
              ),
              child: ProjectCardHeader(
                project: project,
                summary: summarizeTasks(const [], today: today()),
                editable: false,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
