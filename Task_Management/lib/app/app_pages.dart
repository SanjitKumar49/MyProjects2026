import 'package:get/get.dart';

import '../presentation/views/auth/login_view.dart';
import '../presentation/views/auth/register_view.dart';
import '../presentation/views/splash/splash_view.dart';
import '../presentation/views/task/task_detail_view.dart';
import '../presentation/views/task/task_form_view.dart';
import '../presentation/views/task/task_list_view.dart';
import 'bindings/page_bindings.dart';
import '../routes/app_routes.dart';

class AppPages {
  AppPages._();

  static final List<GetPage<dynamic>> pages = <GetPage<dynamic>>[
    GetPage(
      name: Routes.splash,
      page: () => const SplashView(),
      binding: SplashBinding(),
    ),
    GetPage(
      name: Routes.login,
      page: () => const LoginView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: Routes.register,
      page: () => const RegisterView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: Routes.taskList,
      page: () => const TaskListView(),
      binding: TaskListBinding(),
    ),
    GetPage(
      name: Routes.taskForm,
      page: () => const TaskFormView(),
      binding: TaskFormBinding(),
    ),
    GetPage(
      name: Routes.taskDetail,
      page: () => const TaskDetailView(),
      binding: TaskDetailBinding(),
    ),
  ];
}
