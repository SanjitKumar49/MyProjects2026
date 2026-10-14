import 'package:get/get.dart';

import '../../core/constants/firestore_constants.dart';
import '../../core/enums/enums.dart';
import '../../core/utils/app_snackbar.dart';
import '../../core/utils/error_messages.dart';
import '../../data/models/task_model.dart';
import '../../data/repositories/task_repository.dart';
import '../../data/repositories/user_repository.dart';
import 'auth_controller.dart';

class TaskDetailController extends GetxController {
  TaskDetailController({required TaskRepository taskRepository})
    : _repository = taskRepository;

  final TaskRepository _repository;

  final Rxn<TaskModel> task = Rxn<TaskModel>();
  final RxBool isDeleting = false.obs;
  final RxnString errorMessage = RxnString();
  final RxnString creatorName = RxnString();

  bool get canManage {
    final current = task.value;
    if (current == null) return false;
    return Get.find<AuthController>().canManage(current.createdBy);
  }

  bool get isAdmin => Get.find<AuthController>().isAdmin;

  @override
  void onInit() {
    super.onInit();
    final arguments = Get.arguments;
    if (arguments is TaskModel) {
      task.value = arguments;
    } else if (arguments is Map) {
      task.value = arguments['task'] as TaskModel?;
    }
    _loadCreatorName();
  }

  Future<void> reloadTask() async {
    final id = task.value?.id;
    if (id == null) return;
    try {
      final latest = await _repository.getTask(id);
      if (latest != null) task.value = latest;
      await _loadCreatorName();
    } catch (error) {
      errorMessage.value = ErrorMessages.fromFirestore(error);
    }
  }

  Future<void> _loadCreatorName() async {
    final current = task.value;
    if (current == null || !isAdmin) return;
    if (creatorName.value != null) return;
    try {
      final profile = await Get.find<UserRepository>().getProfile(
        current.createdBy,
      );
      creatorName.value = profile?.name.isNotEmpty == true
          ? profile!.name
          : current.createdBy;
    } catch (_) {
      creatorName.value = current.createdBy;
    }
  }

  void applyEditedTask(TaskModel edited) => task.value = edited;

  Future<bool> changeStatus(TaskStatus newStatus) async {
    final current = task.value;
    if (current == null || current.status == newStatus) return true;
    if (!canManage) {
      AppSnackbar.error(
        'Not allowed',
        'You can only change the status of your own tasks.',
      );
      return false;
    }

    final previous = current;
    final optimistic = current.copyWith(
      status: newStatus,
      version: current.version + 1,
    );

    task.value = optimistic;

    try {
      await _repository.updateTask(
        task: previous,
        expectedVersion: previous.version,
        fields: {FirestoreConstants.fStatus: newStatus.value},
        oldStatus: previous.status,
        newStatus: newStatus,
      );
      return true;
    } catch (error) {
      task.value = previous;
      AppSnackbar.error('Status not updated', ErrorMessages.fromAny(error));
      return false;
    }
  }

  Future<bool> deleteTask() async {
    final current = task.value;
    if (current == null) return false;
    if (!canManage) {
      AppSnackbar.error('Not allowed', 'You can only delete your own tasks.');
      return false;
    }

    isDeleting.value = true;
    try {
      await _repository.deleteTask(current);
      return true;
    } catch (error) {
      errorMessage.value = ErrorMessages.fromFirestore(error);
      AppSnackbar.error('Delete failed', errorMessage.value!);
      return false;
    } finally {
      isDeleting.value = false;
    }
  }
}
