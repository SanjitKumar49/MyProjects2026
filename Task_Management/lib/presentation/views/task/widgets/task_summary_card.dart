import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../controllers/task_list_controller.dart';
import 'task_badges.dart';

class TaskSummaryCard extends StatelessWidget {
  const TaskSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<TaskListController>();

    return Obx(() {
      if (controller.summaryError.value != null &&
          controller.summary.value == null) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ErrorView(
              message: controller.summaryError.value!,
              onRetry: controller.refreshTasks,
            ),
          ),
        );
      }

      final summary = controller.summary.value;
      return Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          child: Row(
            children: [
              _Counter(
                label: 'Total',
                value: summary?.total ?? 0,
                color: Theme.of(context).colorScheme.primary,
                icon: Icons.list_alt_rounded,
              ),
              _Counter(
                label: 'To Do',
                value: summary?.pending ?? 0,
                color: statusColor(TaskStatus.todo),
                icon: Icons.radio_button_unchecked_rounded,
              ),
              _Counter(
                label: 'In Progress',
                value: summary?.inProgress ?? 0,
                color: statusColor(TaskStatus.inProgress),
                icon: Icons.timelapse_rounded,
              ),
              _Counter(
                label: 'Completed',
                value: summary?.completed ?? 0,
                color: statusColor(TaskStatus.completed),
                icon: Icons.check_circle_rounded,
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _Counter extends StatelessWidget {
  const _Counter({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final int value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(height: 6),
              Text(
                '$value',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
