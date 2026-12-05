import 'dart:async';

import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/usecases/project_usecases.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'projects_cubit.freezed.dart';

@freezed
sealed class ProjectsState with _$ProjectsState {
  /// ยังอ่านจากฐานข้อมูลไม่เสร็จ — สั้นมากเพราะเป็นฐานข้อมูลในเครื่อง
  const factory ProjectsState.loading() = ProjectsLoading;

  const factory ProjectsState.loaded(List<Project> projects) = ProjectsLoaded;
}

/// ถือรายการโปรเจกต์ให้หน้า Space
///
/// subscribe กับ stream ของ repository ทำให้ทุกการเพิ่ม/แก้/ลบสะท้อนขึ้นจอเอง
/// โดยไม่ต้องสั่งโหลดใหม่หลังบันทึก
class ProjectsCubit extends Cubit<ProjectsState> {
  ProjectsCubit({
    required this.watchProjects,
    required this.createProject,
    required this.updateProject,
    required this.deleteProject,
  }) : super(const ProjectsState.loading());

  final WatchProjects watchProjects;
  final CreateProject createProject;
  final UpdateProject updateProject;
  final DeleteProject deleteProject;

  StreamSubscription<List<Project>>? _subscription;

  /// โปรเจกต์ที่มีอยู่ตอนนี้ ระหว่างยังโหลดไม่เสร็จถือว่ายังไม่มี
  ///
  /// ทุกฟอร์มที่ให้เลือกโปรเจกต์ต้องแตกสถานะแบบเดียวกันหมด (งาน · นัดหมาย ·
  /// บริการใน ticket 10) แยก switch ไว้ที่นี่ที่เดียว ไม่ให้ไปซ้ำในทุก launcher
  List<Project> get projectsOrEmpty => switch (state) {
    ProjectsLoaded(:final projects) => projects,
    ProjectsLoading() => const <Project>[],
  };

  void start() {
    _subscription ??= watchProjects().listen(
      (projects) => emit(ProjectsState.loaded(projects)),
    );
  }

  /// คืนโปรเจกต์ที่สร้าง ฟอร์มงานที่เปิดฟอร์มนี้ซ้อนจะเลือกโปรเจกต์ใหม่ให้เลย
  Future<Project> create({
    required String name,
    required String color,
    DateTime? startDate,
    DateTime? endDate,
  }) => createProject(
    name: name,
    color: color,
    startDate: startDate,
    endDate: endDate,
  );

  Future<void> update(Project project) => updateProject(project);

  Future<void> delete(String id) => deleteProject(id);

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
