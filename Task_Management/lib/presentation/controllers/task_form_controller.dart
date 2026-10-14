import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/firestore_constants.dart';
import '../../core/enums/enums.dart';
import '../../core/utils/app_exceptions.dart';
import '../../core/utils/error_messages.dart';
import '../../data/models/task_model.dart';
import '../../data/repositories/task_repository.dart';
import '../../services/ad_frequency_controller.dart';
import '../../services/ad_service.dart';
import 'auth_controller.dart';

class TaskFormController extends GetxController {
  TaskFormController({required TaskRepository taskRepository})
    : _repository = taskRepository;

  final TaskRepository _repository;

  final TextEditingController titleController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();

  final Rx<TaskStatus> status = TaskStatus.todo.obs;
  final Rx<TaskPriority> priority = TaskPriority.medium.obs;
  final Rxn<DateTime> dueDate = Rxn<DateTime>();

  final RxBool isLoading = false.obs;
  final RxnString errorMessage = RxnString();

  TaskModel? _editingTask;
  TaskModel? get editingTask => _editingTask;
  bool get isEditMode => _editingTask != null;

  @override
  void onInit() {
    super.onInit();
    _readArguments();
  }

  @override
  void onClose() {
    titleController.dispose();
    descriptionController.dispose();
    super.onClose();
  }

  void _readArguments() {
    final arguments = Get.arguments;
    TaskModel? task;
    if (arguments is TaskModel) {
      task = arguments;
    } else if (arguments is Map) {
      task = arguments['task'] as TaskModel?;
    }
    if (task == null) return;

    _editingTask = task;
    titleController.text = task.title;
    descriptionController.text = task.description;
    status.value = task.status;
    priority.value = task.priority;
    dueDate.value = task.dueDate;
  }

  void setStatus(TaskStatus value) => status.value = value;
  void setPriority(TaskPriority value) => priority.value = value;

  void setDueDate(DateTime value) =>
      dueDate.value = DateTime(value.year, value.month, value.day, 12);

  void clearDueDate() => dueDate.value = null;

  Future<bool> save() async {
    errorMessage.value = null;
    isLoading.value = true;
    try {
      if (isEditMode) {
        await _updateExistingTask();
      } else {
        await _createTask();
      }
      return true;
    } catch (error) {
      errorMessage.value = ErrorMessages.fromAny(error);
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _createTask() async {
    final uid = Get.find<AuthController>().firebaseUser.value?.uid;
    if (uid == null) {
      throw const ValidationException('Session expired. Please sign in again.');
    }

    await _repository.createTask(
      TaskModel(
        id: '',
        title: titleController.text.trim(),
        description: descriptionController.text.trim(),
        status: status.value,
        priority: priority.value,
        dueDate: dueDate.value,
        createdBy: uid,
        version: 1,
      ),
    );

    _handleInterstitialAfterCreate();
  }

  Future<void> _updateExistingTask() async {
    final original = _editingTask!;
    final title = titleController.text.trim();
    final description = descriptionController.text.trim();

    final fields = <String, dynamic>{};
    if (title != original.title) {
      fields[FirestoreConstants.fTitle] = title;
    }
    if (description != original.description) {
      fields[FirestoreConstants.fDescription] = description;
    }
    if (status.value != original.status) {
      fields[FirestoreConstants.fStatus] = status.value.value;
    }
    if (priority.value != original.priority) {
      fields[FirestoreConstants.fPriority] = priority.value.value;
    }
    if (!_isSameDay(dueDate.value, original.dueDate)) {
      fields[FirestoreConstants.fDueDate] = dueDate.value == null
          ? null
          : Timestamp.fromDate(dueDate.value!);
    }

    if (fields.isEmpty) return;

    await _repository.updateTask(
      task: original,
      expectedVersion: original.version,
      fields: fields,
      oldStatus: original.status,
      newStatus: status.value,
    );
  }

  bool _isSameDay(DateTime? a, DateTime? b) {
    if (a == null && b == null) return true;
    if (a == null || b == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  void _handleInterstitialAfterCreate() {
    final frequency = Get.find<AdFrequencyController>();
    if (!frequency.registerOperationAndCheck()) return;
    unawaited(_showInterstitialWhenReady(frequency));
  }

  Future<void> _showInterstitialWhenReady(
    AdFrequencyController frequency,
  ) async {
    final shown = await Get.find<AdService>().showInterstitialIfReady();
    if (shown) {
      frequency.markShown();
    } else {
      frequency.markNotShown();
    }
  }
}
