import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/enums/enums.dart';
import '../../../core/utils/app_snackbar.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/error_banner.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/task_form_controller.dart';
import 'widgets/task_badges.dart';

class TaskFormView extends StatefulWidget {
  const TaskFormView({super.key});

  @override
  State<TaskFormView> createState() => _TaskFormViewState();
}

class _TaskFormViewState extends State<TaskFormView> {
  final _formKey = GlobalKey<FormState>();

  TaskFormController get controller => Get.find<TaskFormController>();

  @override
  void initState() {
    super.initState();
  }

  Future<void> _pickDueDate() async {
    final initial = controller.dueDate.value ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (picked != null) controller.setDueDate(picked);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final isEdit = controller.isEditMode;
    final saved = await controller.save();
    if (!mounted) return;

    if (saved) {
      Get.back<void>();
      final isAdmin = Get.find<AuthController>().isAdmin;
      AppSnackbar.success(
        isEdit ? 'Task updated' : 'Task created',
        isEdit
            ? 'Your changes were saved.'
            : (isAdmin
                  ? 'The task has been added.'
                  : 'It is now saved in your task list.'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(controller.isEditMode ? 'Edit task' : 'New task'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Obx(() {
            final loading = controller.isLoading.value;
            return Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    controller: controller.titleController,
                    label: 'Title',
                    hint: 'e.g. Prepare the release notes',
                    prefixIcon: Icons.title_rounded,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    validator: Validators.taskTitle,
                    enabled: !loading,
                  ),
                  const SizedBox(height: 18),
                  AppTextField(
                    controller: controller.descriptionController,
                    label: 'Description',
                    hint: 'Add more context (optional)',
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    validator: Validators.taskDescription,
                    enabled: !loading,
                  ),
                  const SizedBox(height: 18),
                  _SectionLabel('Status'),
                  const SizedBox(height: 8),
                  Obx(
                    () => Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final status in TaskStatus.values)
                          ChoiceChip(
                            avatar: Icon(
                              status == controller.status.value
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 16,
                              color: statusColor(status),
                            ),
                            label: Text(
                              status.label,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: controller.status.value == status
                                    ? Theme.of(
                                        context,
                                      ).colorScheme.onPrimaryContainer
                                    : Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            selected: controller.status.value == status,
                            onSelected: (_) => controller.setStatus(status),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _SectionLabel('Priority'),
                  const SizedBox(height: 8),
                  Obx(
                    () => Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final priority in TaskPriority.values)
                          ChoiceChip(
                            label: Text(
                              priority.label,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: controller.priority.value == priority
                                    ? Theme.of(
                                        context,
                                      ).colorScheme.onPrimaryContainer
                                    : Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            selected: controller.priority.value == priority,
                            onSelected: (_) => controller.setPriority(priority),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _SectionLabel('Due date'),
                  const SizedBox(height: 8),
                  Obx(() {
                    final due = controller.dueDate.value;
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          Icons.event_rounded,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        title: Text(
                          due == null
                              ? 'No due date'
                              : DateFormat.yMMMMd().format(due),
                        ),
                        subtitle: Text(
                          due == null
                              ? 'Tap to choose a date'
                              : 'Tap to change the date',
                        ),
                        trailing: due == null
                            ? null
                            : IconButton(
                                tooltip: 'Clear due date',
                                icon: const Icon(Icons.close_rounded),
                                onPressed: controller.clearDueDate,
                              ),
                        onTap: _pickDueDate,
                      ),
                    );
                  }),
                  Obx(() {
                    final error = controller.errorMessage.value;
                    if (error == null) return const SizedBox(height: 22);
                    return Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: ErrorBanner(message: error),
                    );
                  }),
                  const SizedBox(height: 22),
                  Obx(
                    () => AppButton(
                      label: controller.isEditMode
                          ? 'Save changes'
                          : 'Create task',
                      icon: controller.isEditMode
                          ? Icons.save_rounded
                          : Icons.add_rounded,
                      loading: controller.isLoading.value,
                      onPressed: _save,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    );
  }
}
