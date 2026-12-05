import 'dart:async';

import 'package:chronoshifts/core/domain/date_range.dart';
import 'package:chronoshifts/core/domain/name_rules.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/app_date_field.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_picker.dart';
import 'package:flutter/material.dart';

/// ค่าที่ฟอร์มส่งกลับตอนกดบันทึก
typedef TaskDraft = ({
  String title,
  String? projectId,
  DateTime? startDate,
  DateTime? endDate,
  String detail,
  String note,
});

/// ฟอร์มสร้าง/แก้ไขงาน
///
/// เหมือนฟอร์มโปรเจกต์ ตัวฟอร์มไม่รู้จัก cubit หรือฐานข้อมูล
class TaskFormSheet extends StatefulWidget {
  const TaskFormSheet({
    required this.projects,
    required this.onSave,
    this.task,
    this.defaultProjectId,
    this.defaultDate,
    this.onDelete,
    this.onCancel,
    this.onCreateProject,
    super.key,
  });

  final List<Project> projects;

  /// `null` = สร้างใหม่
  final Task? task;

  /// โปรเจกต์ที่ Space กรองอยู่ ใช้เป็นค่าตั้งต้นตอนสร้างงานใหม่
  final String? defaultProjectId;

  /// วันตั้งต้นของงานใหม่ `null` = วันนี้
  final DateTime? defaultDate;
  final ValueChanged<TaskDraft> onSave;

  /// เรียกหลังผู้ใช้ยืนยันแล้วเท่านั้น
  final VoidCallback? onDelete;

  /// ปุ่มปิดบนหัวฟอร์ม `null` = ปิดด้วย Navigator
  final VoidCallback? onCancel;

  /// ชิป "+ โปรเจกต์ใหม่" เปิดฟอร์มโปรเจกต์ คืนโปรเจกต์ที่สร้าง หรือ `null`
  /// เมื่อผู้ใช้ปิดไป `null` = ไม่มีชิปนี้
  final Future<Project?> Function()? onCreateProject;

  @override
  State<TaskFormSheet> createState() => _TaskFormSheetState();
}

class _TaskFormSheetState extends State<TaskFormSheet> {
  late final TextEditingController _title = TextEditingController(
    text: widget.task?.title ?? '',
  );
  late final TextEditingController _detail = TextEditingController(
    text: widget.task?.detail ?? '',
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.task?.note ?? '',
  );
  final _titleFocus = FocusNode();

  // ค่าตั้งต้นมีไว้สำหรับงานใหม่เท่านั้น ห้ามใช้ `??` ตรงนี้ — งานเดิมที่อยู่
  // กล่องเข้ามี projectId เป็น null อยู่แล้ว มันจะตกไปกินตัวกรองแล้วถูกย้าย
  // เข้าโปรเจกต์ตอนกดบันทึกโดยที่ผู้ใช้ไม่ได้สั่ง
  late String? _projectId = _isEditing
      ? widget.task!.projectId
      : widget.defaultProjectId;
  // งานใหม่ตั้งต้นเป็น "วันนี้ถึงวันนี้" ตามต้นแบบ
  // ผู้ใช้ล้างทิ้งได้ถ้างานนั้นไม่มีกำหนด
  late DateTime? _start = _isEditing
      ? widget.task!.startDate
      : widget.defaultDate ?? today();
  late DateTime? _end = _isEditing
      ? widget.task!.endDate
      : widget.defaultDate ?? today();

  /// ฟอร์มที่เพิ่งเปิดยังไม่ควรแดง รอให้ผู้ใช้แตะต้องช่องชื่อหรือกดบันทึกก่อน
  bool _titleTouched = false;
  bool _submitAttempted = false;

  /// โปรเจกต์ที่เพิ่งสร้างจากชิป "+ โปรเจกต์ใหม่" รายการจากฐานข้อมูลอาจยัง
  /// ตามมาไม่ทัน ชิปต้องขึ้นทันทีพร้อมถูกเลือกไว้
  Project? _created;

  bool get _isEditing => widget.task != null;

  List<Project> get _projects {
    final created = _created;
    final projects = widget.projects;
    if (created == null || projects.any((p) => p.id == created.id)) {
      return projects;
    }
    return [...projects, created];
  }

  DateRangeError? get _rangeError => validateDateRange(_start, _end);

  NameError? get _titleRule =>
      validateName(_title.text, maxLength: taskTitleMaxLength);

  String? get _titleError => switch (_titleRule) {
    NameError.tooLong => 'ชื่องานยาวเกิน $taskTitleMaxLength ตัวอักษร',
    NameError.empty when _titleTouched || _submitAttempted =>
      'ใส่ชื่องานก่อนบันทึก',
    _ => null,
  };

  bool get _canSave => _titleRule == null && _rangeError == null;

  @override
  void dispose() {
    _title.dispose();
    _detail.dispose();
    _note.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  /// แตะบันทึกตอนยังบันทึกไม่ได้ — บอกว่าขาดอะไรแล้วพาไปช่องนั้น
  void _revealErrors() {
    setState(() => _submitAttempted = true);
    if (_titleRule != null) _titleFocus.requestFocus();
  }

  void _clearTitle() {
    setState(() {
      _title.clear();
      _titleTouched = true;
    });
    _titleFocus.requestFocus();
  }

  Future<void> _createProject() async {
    final created = await widget.onCreateProject!();
    if (created == null || !mounted) return;
    setState(() {
      _created = created;
      _projectId = created.id;
    });
  }

  Future<void> _confirmDelete() async {
    final confirmed = await confirmSheetDelete(
      context,
      title: 'ลบงานนี้?',
      message: 'งาน รายละเอียด และหมายเหตุจะหายไปจากรายการ',
      confirmLabel: 'ลบงาน',
    );
    if (confirmed && mounted) widget.onDelete?.call();
  }

  void _submit() {
    widget.onSave((
      title: _title.text.trim(),
      projectId: _projectId,
      startDate: _start,
      endDate: _end,
      detail: _detail.text.trim(),
      note: _note.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: sheetFieldTheme(context),
      child: SheetShell(
        title: _isEditing ? 'แก้ไขงาน' : 'งานใหม่',
        accent: spaceAccent,
        icon: Icons.check_rounded,
        closable: true,
        onClose: widget.onCancel,
        bottomBar: SheetSaveBar(
          label: _isEditing ? 'บันทึกการแก้ไข' : 'บันทึก',
          accent: spaceAccent,
          onSave: _canSave ? _submit : null,
          onDisabledTap: _revealErrors,
          onDelete: widget.onDelete == null
              ? null
              : () => unawaited(_confirmDelete()),
        ),
        children: [
          SheetField(
            label: 'ชื่องาน',
            child: SheetNameField(
              controller: _title,
              focusNode: _titleFocus,
              autofocus: !_isEditing,
              hintText: 'เช่น ออกแบบหน้าแรก',
              maxLength: taskTitleMaxLength,
              errorText: _titleError,
              clearLabel: 'ล้างชื่องาน',
              onChanged: (_) => setState(() => _titleTouched = true),
              onClear: _clearTitle,
            ),
          ),
          SheetField(
            label: 'โปรเจกต์',
            child: ProjectPicker(
              projects: _projects,
              selectedId: _projectId,
              onSelect: (id) => setState(() => _projectId = id),
              onCreate: widget.onCreateProject == null
                  ? null
                  : () => unawaited(_createProject()),
            ),
          ),
          AppDateRangeFields(
            start: _start,
            end: _end,
            pickerTitle: 'วันที่ของงาน',
            showShortcuts: true,
            onChanged: (value) => setState(() {
              _start = value.start;
              _end = value.end;
            }),
          ),
          if (_rangeError != null)
            const SheetError('วันจบต้องไม่มาก่อนวันเริ่ม'),
          SheetLongTextField(
            controller: _detail,
            label: 'รายละเอียดงาน',
            hintText: 'สิ่งที่ต้องทำ ขั้นตอน หรือเกณฑ์ว่างานนี้เสร็จเมื่อไหร่',
            clearLabel: 'ล้างรายละเอียดงาน',
            minLines: 3,
          ),
          SheetLongTextField(
            controller: _note,
            label: 'หมายเหตุ',
            hintText: 'โน้ตเพิ่มเติม เช่น สิ่งที่ต้องรอ หรือลิงก์อ้างอิง',
            clearLabel: 'ล้างหมายเหตุ',
            minLines: 2,
          ),
        ],
      ),
    );
  }
}
