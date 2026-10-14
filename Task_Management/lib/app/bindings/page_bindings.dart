import 'package:get/get.dart';

import '../../data/repositories/task_repository.dart';
import '../../presentation/controllers/splash_controller.dart';
import '../../presentation/controllers/task_detail_controller.dart';
import '../../presentation/controllers/task_form_controller.dart';
import '../../presentation/controllers/task_list_controller.dart';

class SplashBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SplashController>(SplashController.new);
  }
}

class AuthBinding extends Bindings {
  @override
  void dependencies() {}
}

class TaskListBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<TaskListController>(
      () => TaskListController(taskRepository: Get.find<TaskRepository>()),
    );
  }
}

class TaskFormBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<TaskFormController>(
      () => TaskFormController(taskRepository: Get.find<TaskRepository>()),
    );
  }
}

class TaskDetailBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<TaskDetailController>(
      () => TaskDetailController(taskRepository: Get.find<TaskRepository>()),
    );
  }
}
