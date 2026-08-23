import 'package:chronoshifts/core/domain/date_range.dart';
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
    this.onDelete,
    super.key,
  });

  final List<Project> projects;

  /// `null` = สร้างใหม่
  final Task? task;

  /// โปรเจกต์ที่ Space กรองอยู่ ใช้เป็นค่าตั้งต้นตอนสร้างงานใหม่
  final String? defaultProjectId;
  final ValueChanged<TaskDraft> onSave;
  final VoidCallback? onDelete;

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

  // ค่าตั้งต้นมีไว้สำหรับงานใหม่เท่านั้น ห้ามใช้ `??` ตรงนี้ — งานเดิมที่อยู่
  // กล่องเข้ามี projectId เป็น null อยู่แล้ว มันจะตกไปกินตัวกรองแล้วถูกย้าย
  // เข้าโปรเจกต์ตอนกดบันทึกโดยที่ผู้ใช้ไม่ได้สั่ง
  late String? _projectId = _isEditing
      ? widget.task!.projectId
      : widget.defaultProjectId;
  // งานใหม่ตั้งต้นเป็น "วันนี้ถึงวันนี้" ตามต้นแบบ
  // ผู้ใช้ล้างทิ้งได้ถ้างานนั้นไม่มีกำหนด
  late DateTime? _start = _isEditing ? widget.task!.startDate : today();
  late DateTime? _end = _isEditing ? widget.task!.endDate : today();

  bool get _isEditing => widget.task != null;

  DateRangeError? get _rangeError => validateDateRange(_start, _end);

  bool get _canSave => _title.text.trim().isNotEmpty && _rangeError == null;

  @override
  void dispose() {
    _title.dispose();
    _detail.dispose();
    _note.dispose();
    super.dispose();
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
    return SheetShell(
      title: _isEditing ? 'แก้ไขงาน' : 'งานใหม่',
      accent: spaceAccent,
      bottomBar: SheetSaveBar(
        label: _isEditing ? 'บันทึกการแก้ไข' : 'บันทึก',
        onSave: _canSave ? _submit : null,
        onDelete: widget.onDelete,
      ),
      children: [
        SheetField(
          label: 'ชื่องาน',
          child: TextField(
            controller: _title,
            autofocus: !_isEditing,
            onChanged: (_) => setState(() {}),
            // ตรงกับ withLength(max: 200) ของคอลัมน์ title — ถ้าไม่กันตรงนี้
            // drift จะโยนตอน insert ใน unawaited() แล้วงานหายเงียบ ๆ
            maxLength: 200,
            decoration: const InputDecoration(
              hintText: 'เช่น ออกแบบหน้าแรก',
              counterText: '',
            ),
          ),
        ),
        SheetField(
          label: 'โปรเจกต์',
          child: ProjectPicker(
            projects: widget.projects,
            selectedId: _projectId,
            onSelect: (id) => setState(() => _projectId = id),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SheetField(
                label: 'วันเริ่ม',
                child: AppDateField(
                  value: _start,
                  clearable: true,
                  onChanged: (value) => setState(() => _start = value),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SheetField(
                label: 'วันจบ',
                child: AppDateField(
                  value: _end,
                  clearable: true,
                  onChanged: (value) => setState(() => _end = value),
                ),
              ),
            ),
          ],
        ),
        if (_rangeError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'วันจบต้องไม่มาก่อนวันเริ่ม',
              style: Theme.of(context).textTheme.labelSmall!.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ),
        SheetField(
          label: 'รายละเอียดงาน',
          child: TextField(
            controller: _detail,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'สิ่งที่ต้องทำในงานนี้…',
            ),
          ),
        ),
        SheetField(
          label: 'หมายเหตุ',
          child: TextField(
            controller: _note,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'โน้ตเพิ่มเติม เช่น สิ่งที่ต้องรอ หรือลิงก์อ้างอิง',
            ),
          ),
        ),
      ],
    );
  }
}
