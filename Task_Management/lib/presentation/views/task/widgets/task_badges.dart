import 'package:flutter/material.dart';

import '../../../../core/enums/enums.dart';

Color statusColor(TaskStatus status) => switch (status) {
  TaskStatus.todo => const Color(0xFF546E7A),
  TaskStatus.inProgress => const Color(0xFFEF6C00),
  TaskStatus.completed => const Color(0xFF2E7D32),
};

Color priorityColor(TaskPriority priority) => switch (priority) {
  TaskPriority.low => const Color(0xFF2E7D32),
  TaskPriority.medium => const Color(0xFF1565C0),
  TaskPriority.high => const Color(0xFFEF6C00),
  TaskPriority.urgent => const Color(0xFFC62828),
};

String statusLabel(TaskStatus status) => switch (status) {
  TaskStatus.todo => 'To Do',
  TaskStatus.inProgress => 'In Progress',
  TaskStatus.completed => 'Completed',
};

class TaskStatusChip extends StatelessWidget {
  const TaskStatusChip({super.key, required this.status, this.compact = false});

  final TaskStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return _Pill(
      label: statusLabel(status),
      color: color,
      icon: switch (status) {
        TaskStatus.todo => Icons.radio_button_unchecked_rounded,
        TaskStatus.inProgress => Icons.timelapse_rounded,
        TaskStatus.completed => Icons.check_circle_rounded,
      },
      compact: compact,
    );
  }
}

class TaskPriorityChip extends StatelessWidget {
  const TaskPriorityChip({
    super.key,
    required this.priority,
    this.compact = false,
  });

  final TaskPriority priority;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return _Pill(
      label: priority.label,
      color: priorityColor(priority),
      icon: switch (priority) {
        TaskPriority.low => Icons.keyboard_arrow_down_rounded,
        TaskPriority.medium => Icons.drag_handle_rounded,
        TaskPriority.high => Icons.keyboard_arrow_up_rounded,
        TaskPriority.urgent => Icons.priority_high_rounded,
      },
      compact: compact,
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.color,
    required this.icon,
    required this.compact,
  });

  final String label;
  final Color color;
  final IconData icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 12 : 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
