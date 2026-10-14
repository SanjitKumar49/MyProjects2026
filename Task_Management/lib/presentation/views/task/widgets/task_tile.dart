import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../../core/enums/enums.dart';
import '../../../../data/models/task_model.dart';
import '../../../../routes/app_routes.dart';
import '../../../controllers/task_list_controller.dart';
import 'task_badges.dart';

class TaskTile extends StatelessWidget {
  const TaskTile({super.key, required this.task});

  final TaskModel task;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<TaskListController>();
    final scheme = Theme.of(context).colorScheme;
    final canManage = controller.canManage(task);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Get.toNamed<void>(Routes.taskDetail, arguments: task),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 6, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        if (task.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            task.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: canManage
                                  ? () => _changeStatus(context)
                                  : null,
                              child: TaskStatusChip(
                                status: task.status,
                                compact: true,
                              ),
                            ),
                            TaskPriorityChip(
                              priority: task.priority,
                              compact: true,
                            ),
                            if (task.dueDate != null)
                              _DueDate(
                                dueDate: task.dueDate!,
                                overdue: task.isOverdue,
                              ),
                            if (!canManage)
                              Text(
                                'read only',
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(color: scheme.outline),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (canManage)
                    PopupMenuButton<String>(
                      tooltip: 'Task actions',
                      onSelected: (value) {
                        if (value == 'edit') {
                          Get.toNamed<void>(Routes.taskForm, arguments: task);
                        } else if (value == 'delete') {
                          _confirmDelete(context, controller);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: 'edit', child: Text('Edit task')),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete task'),
                        ),
                      ],
                    )
                  else
                    const SizedBox(width: 8),
                ],
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 6,
              child: ColoredBox(color: priorityColor(task.priority)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _changeStatus(BuildContext context) async {
    final controller = Get.find<TaskListController>();
    final selected = await showModalBottomSheet<TaskStatus>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('Change status'),
            ),
            for (final status in TaskStatus.values)
              ListTile(
                leading: Icon(
                  status == task.status
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: statusColor(status),
                ),
                title: Text(statusLabel(status)),
                onTap: () => Navigator.of(context).pop(status),
              ),
          ],
        ),
      ),
    );
    if (selected != null) {
      await controller.changeStatus(task, selected);
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    TaskListController controller,
  ) async {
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
      await controller.deleteTask(task);
    }
  }
}

class _DueDate extends StatelessWidget {
  const _DueDate({required this.dueDate, required this.overdue});

  final DateTime dueDate;
  final bool overdue;

  @override
  Widget build(BuildContext context) {
    final color = overdue
        ? Theme.of(context).colorScheme.error
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.event_rounded, size: 13, color: color),
        const SizedBox(width: 4),
        Text(
          DateFormat.yMMMd().format(dueDate),
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: overdue ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
