import 'dart:async';

import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/usecases/task_usecases.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'tasks_cubit.freezed.dart';

@freezed
sealed class TasksState with _$TasksState {
  const factory TasksState.loading() = TasksLoading;

  const factory TasksState.loaded(List<Task> tasks) = TasksLoaded;
}

/// ถือรายการงานให้หน้า Space (และไทม์ไลน์ใน ticket 07)
class TasksCubit extends Cubit<TasksState> {
  TasksCubit({
    required this.watchTasks,
    required this.createTask,
    required this.updateTask,
    required this.deleteTask,
    required this.toggleTaskDone,
  }) : super(const TasksState.loading());

  final WatchTasks watchTasks;
  final CreateTask createTask;
  final UpdateTask updateTask;
  final DeleteTask deleteTask;
  final ToggleTaskDone toggleTaskDone;

  StreamSubscription<List<Task>>? _subscription;

  void start() {
    _subscription ??= watchTasks().listen(
      (tasks) => emit(TasksState.loaded(tasks)),
    );
  }

  Future<void> create({
    required String title,
    String? projectId,
    DateTime? startDate,
    DateTime? endDate,
    String detail = '',
    String note = '',
  }) => createTask(
    title: title,
    projectId: projectId,
    startDate: startDate,
    endDate: endDate,
    detail: detail,
    note: note,
  );

  Future<void> update(Task task) => updateTask(task);

  Future<void> delete(String id) => deleteTask(id);

  Future<void> toggleDone(Task task) => toggleTaskDone(task);

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
