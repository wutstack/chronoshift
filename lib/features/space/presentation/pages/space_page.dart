import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/empty_state.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_sheet_launcher.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Lens Space — งานจัดกลุ่มตามโปรเจกต์
///
/// ticket 04 จะเติมงานเข้าไปใต้หัวกลุ่ม และเปลี่ยนให้กลุ่มที่ไม่มีงานถูกซ่อน
/// ในมุมมอง "ทั้งหมด"
class SpacePage extends StatelessWidget {
  const SpacePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProjectsCubit, ProjectsState>(
      builder: (context, state) => switch (state) {
        ProjectsLoading() => const SizedBox.shrink(),
        ProjectsLoaded(:final projects) => _Loaded(projects: projects),
      },
    );
  }
}

class _Loaded extends StatelessWidget {
  const _Loaded({required this.projects});

  final List<Project> projects;

  @override
  Widget build(BuildContext context) {
    if (projects.isEmpty) {
      return const EmptyState(
        icon: Icons.inbox_outlined,
        title: 'ยังไม่มีโปรเจกต์',
        message: 'แตะ "+ โปรเจกต์" ด้านบนเพื่อเริ่มจัดกลุ่มงานของคุณ',
        accent: spaceAccent,
      );
    }

    return BlocBuilder<ProjectFilterCubit, String?>(
      builder: (context, selectedId) {
        final visible = selectedId == null
            ? projects
            : projects.where((p) => p.id == selectedId).toList();

        return Column(
          children: [
            ProjectTabs(
              projects: projects,
              selectedId: selectedId,
              onSelect: (id) => id == null
                  ? context.read<ProjectFilterCubit>().selectAll()
                  : context.read<ProjectFilterCubit>().select(id),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 132),
                itemCount: visible.length,
                itemBuilder: (context, index) =>
                    _ProjectGroup(project: visible[index]),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// หัวกลุ่มของโปรเจกต์ — งานจะมาอยู่ใต้ตัวนี้ใน ticket 04
class _ProjectGroup extends StatelessWidget {
  const _ProjectGroup({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final range = thaiRange(project.startDate, project.endDate);

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        children: [
          ProjectDot(
            color: paletteColorOf(project.color),
            size: 11,
            ring: true,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              project.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyLarge,
            ),
          ),
          if (range != null) ...[
            const SizedBox(width: 8),
            Text(
              range,
              style: text.labelSmall!.copyWith(color: t.ink3),
            ),
          ],
          Semantics(
            button: true,
            label: 'แก้ไขโปรเจกต์ ${project.name}',
            child: GestureDetector(
              onTap: () => openProjectSheet(context, project: project),
              child: Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Icon(Icons.edit_outlined, size: 18, color: t.ink3),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
