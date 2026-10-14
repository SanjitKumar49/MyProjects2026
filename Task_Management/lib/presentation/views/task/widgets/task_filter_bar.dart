import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/enums/enums.dart';
import '../../../controllers/task_list_controller.dart';

class TaskFilterBar extends StatelessWidget {
  const TaskFilterBar({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<TaskListController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Obx(
          () => _ChipsRow<TaskStatus>(
            values: TaskStatus.values,
            selected: controller.statusFilter.value,
            labelOf: (status) => status.label,
            onSelected: controller.setStatusFilter,
          ),
        ),
        const SizedBox(height: 6),
        Obx(
          () => _ChipsRow<TaskPriority>(
            values: TaskPriority.values,
            selected: controller.priorityFilter.value,
            labelOf: (priority) => priority.label,
            onSelected: controller.setPriorityFilter,
          ),
        ),
      ],
    );
  }
}

class _ChipsRow<T> extends StatelessWidget {
  const _ChipsRow({
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
  });

  final List<T> values;
  final T? selected;
  final String Function(T value) labelOf;
  final void Function(T? value) onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(
                'All',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: selected == null
                      ? scheme.onPrimaryContainer
                      : scheme.onSurface,
                ),
              ),
              selected: selected == null,
              onSelected: (_) => onSelected(null),
            ),
          ),
          for (final value in values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(
                  labelOf(value),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: selected == value
                        ? scheme.onPrimaryContainer
                        : scheme.onSurface,
                  ),
                ),
                selected: selected == value,
                onSelected: (_) => onSelected(value),
              ),
            ),
        ],
      ),
    );
  }
}
