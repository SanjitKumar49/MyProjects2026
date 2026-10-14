import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../controllers/task_list_controller.dart';

class TaskSearchField extends StatelessWidget {
  const TaskSearchField({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<TaskListController>();
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller.searchController,
          builder: (context, value, _) => TextField(
            controller: controller.searchController,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search tasks by title',
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: value.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: controller.clearSearch,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
