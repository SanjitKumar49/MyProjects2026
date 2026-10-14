import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/enums/enums.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_snackbar.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../routes/app_routes.dart';
import '../../controllers/task_detail_controller.dart';
import 'widgets/task_badges.dart';

class TaskDetailView extends GetView<TaskDetailController> {
  const TaskDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Task details'),
        actions: [
          Obx(() {
            if (!controller.canManage) return const SizedBox.shrink();
            return IconButton(
              tooltip: 'Edit task',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                final task = controller.task.value;
                if (task == null) return;
                await Get.toNamed<void>(Routes.taskForm, arguments: task);
                await controller.reloadTask();
              },
            );
          }),
          Obx(() {
            if (!controller.canManage) return const SizedBox.shrink();
            return IconButton(
              tooltip: 'Delete task',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => _confirmDelete(context),
            );
          }),
        ],
      ),
      body: Obx(() {
        final task = controller.task.value;
        if (task == null) {
          return ErrorView(
            message:
                controller.errorMessage.value ??
                'This task is no longer available.',
            onRetry: controller.reloadTask,
          );
        }

        return Stack(
          children: [
            SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: AppTheme.brandGradient,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.seed.withValues(alpha: 0.28),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                        ),
                        if (task.dueDate != null) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Icon(
                                task.isOverdue
                                    ? Icons.warning_amber_rounded
                                    : Icons.event_rounded,
                                size: 15,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                task.isOverdue
                                    ? 'Overdue • ${DateFormat.yMMMd().format(task.dueDate!)}'
                                    : 'Due ${DateFormat.yMMMd().format(task.dueDate!)}',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      TaskStatusChip(status: task.status),
                      TaskPriorityChip(priority: task.priority),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _SectionTitle('Description'),
                  const SizedBox(height: 6),
                  Text(
                    task.description.isEmpty
                        ? 'No description provided.'
                        : task.description,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 20),
                  _SectionTitle('Change status'),
                  const SizedBox(height: 8),
                  if (controller.canManage)
                    SegmentedButton<TaskStatus>(
                      segments: const [
                        ButtonSegment(
                          value: TaskStatus.todo,
                          label: Text('To Do'),
                          icon: Icon(Icons.radio_button_unchecked_rounded),
                        ),
                        ButtonSegment(
                          value: TaskStatus.inProgress,
                          label: Text('Doing'),
                          icon: Icon(Icons.timelapse_rounded),
                        ),
                        ButtonSegment(
                          value: TaskStatus.completed,
                          label: Text('Done'),
                          icon: Icon(Icons.check_circle_rounded),
                        ),
                      ],
                      selected: {task.status},
                      showSelectedIcon: false,
                      onSelectionChanged: (selection) {
                        final status = selection.first;
                        controller.changeStatus(status);
                      },
                    )
                  else
                    Text(
                      'Only the owner or an admin can change this task.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  const SizedBox(height: 24),
                  Card(
                    child: Column(
                      children: [
                        _MetaRow(
                          icon: Icons.event_rounded,
                          label: 'Due date',
                          value: task.dueDate == null
                              ? 'Not set'
                              : DateFormat.yMMMd().format(task.dueDate!),
                          emphasize: task.isOverdue,
                        ),
                        if (controller.isAdmin)
                          _MetaRow(
                            icon: Icons.person_outline_rounded,
                            label: 'Created by',
                            value:
                                controller.creatorName.value ?? task.createdBy,
                          ),
                        _MetaRow(
                          icon: Icons.schedule_rounded,
                          label: 'Created at',
                          value: _formatDateTime(task.createdAt),
                        ),
                        _MetaRow(
                          icon: Icons.update_rounded,
                          label: 'Last updated',
                          value: _formatDateTime(task.updatedAt),
                          isLast: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (controller.canManage)
                    OutlinedButton.icon(
                      onPressed: () => _confirmDelete(context),
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Delete task'),
                    ),
                ],
              ),
            ),
            Obx(
              () => controller.isDeleting.value
                  ? const ColoredBox(
                      color: Color(0x66000000),
                      child: LoadingView(message: 'Deleting task...'),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        );
      }),
    );
  }

  String _formatDateTime(DateTime? value) =>
      value == null ? '—' : DateFormat.yMMMd().add_jm().format(value);

  Future<void> _confirmDelete(BuildContext context) async {
    final task = controller.task.value;
    if (task == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete task'),
        content: Text('Delete "${task.title}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      final deleted = await controller.deleteTask();
      if (deleted && Get.isRegistered<TaskDetailController>()) {
        Get.back<void>();
        AppSnackbar.success('Task deleted');
      }
    }
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.icon,
    required this.label,
    required this.value,
    this.emphasize = false,
    this.isLast = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool emphasize;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: scheme.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: emphasize ? scheme.error : null,
                        fontWeight: emphasize
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!isLast) const Divider(height: 1, indent: 46),
      ],
    );
  }
}
