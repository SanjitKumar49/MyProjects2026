import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../../routes/app_routes.dart';
import '../../../services/ad_service.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/task_list_controller.dart';
import 'widgets/banner_ad_widget.dart';
import 'widgets/task_filter_bar.dart';
import 'widgets/task_search_field.dart';
import 'widgets/task_summary_card.dart';
import 'widgets/task_tile.dart';

class TaskListView extends GetView<TaskListController> {
  const TaskListView({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();

    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const _AppBarBackground(),
        backgroundColor: AppTheme.seed,
        foregroundColor: Colors.white,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleSpacing: 20,
        title: Obx(
          () => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tasks',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${auth.displayName} • ${auth.isAdmin ? 'Admin' : 'Member'}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        actions: [
          const _RewardedAdButton(),
          PopupMenuButton<String>(
            tooltip: 'Account',
            iconColor: Colors.white,
            onSelected: (value) {
              if (value == 'logout') _confirmLogout(context, auth);
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'logout', child: Text('Sign out')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          const OfflineBanner(),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: const TaskSearchField(),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: TaskFilterBar(),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: TaskSummaryCard(),
          ),
          Expanded(
            child: Column(
              children: [
                Obx(() {
                  final error = controller.errorMessage.value;
                  if (error == null || controller.tasks.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                    child: ErrorBanner(message: error),
                  );
                }),
                Expanded(child: _buildListArea(context)),
              ],
            ),
          ),
          const SafeArea(top: false, child: BannerAdWidget()),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed<void>(Routes.taskForm),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New task'),
      ),
    );
  }

  Widget _buildListArea(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const LoadingView(message: 'Loading tasks...');
      }

      final error = controller.errorMessage.value;
      if (error != null && controller.tasks.isEmpty) {
        return ErrorView(message: error, onRetry: controller.refreshTasks);
      }

      if (controller.tasks.isEmpty) {
        final filtered = controller.hasActiveFilters;
        return EmptyView(
          icon: filtered
              ? Icons.search_off_rounded
              : Icons.playlist_add_check_rounded,
          title: filtered ? 'No matching tasks' : 'No tasks yet',
          message: filtered
              ? 'Try a different search term or clear the filters.'
              : 'Create your first task to get started.',
          actionLabel: filtered ? 'Clear filters' : 'Create task',
          onAction: filtered
              ? controller.clearAllFilters
              : () => Get.toNamed<void>(Routes.taskForm),
        );
      }

      final showFooter =
          controller.isLoadingMore.value ||
          controller.pageError.value != null ||
          !controller.hasMore.value;

      return RefreshIndicator(
        onRefresh: controller.refreshTasks,
        child: ListView.builder(
          controller: controller.scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
          itemCount: controller.tasks.length + (showFooter ? 1 : 0),
          itemBuilder: (context, index) {
            if (index >= controller.tasks.length) {
              return _ListFooter(controller: controller);
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TaskTile(task: controller.tasks[index]),
            );
          },
        ),
      );
    });
  }

  Future<void> _confirmLogout(BuildContext context, AuthController auth) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out'),
        content: const Text('Do you want to sign out of this account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) await auth.logout();
  }
}

class _AppBarBackground extends StatelessWidget {
  const _AppBarBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppTheme.brandGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
    );
  }
}

class _ListFooter extends StatelessWidget {
  const _ListFooter({required this.controller});

  final TaskListController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoadingMore.value) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 20),
          child: Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ),
        );
      }

      final pageError = controller.pageError.value;
      if (pageError != null) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            children: [
              Text(
                pageError,
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: controller.retryLoadMore,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        );
      }

      if (!controller.hasMore.value) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Center(
            child: Text(
              'End of list',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        );
      }

      return const SizedBox(height: 8);
    });
  }
}

class _RewardedAdButton extends StatelessWidget {
  const _RewardedAdButton();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<TaskListController>();
    final ads = Get.find<AdService>();
    return Obx(() {
      if (ads.adFreeSession.value) {
        return const IconButton(
          tooltip: 'Ad free session unlocked',
          onPressed: null,
          icon: Icon(Icons.workspace_premium_rounded),
        );
      }
      if (controller.isRewardLoading.value) {
        return const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            ),
          ),
        );
      }
      return IconButton(
        tooltip: 'Watch a rewarded ad',
        onPressed: controller.watchRewardedAd,
        icon: const Icon(Icons.card_giftcard_rounded),
      );
    });
  }
}
