import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/firestore_constants.dart';
import '../../core/enums/enums.dart';
import '../../core/utils/app_snackbar.dart';
import '../../core/utils/debouncer.dart';
import '../../core/utils/error_messages.dart';
import '../../data/models/task_model.dart';
import '../../data/models/task_summary_model.dart';
import '../../data/repositories/task_repository.dart';
import '../../services/ad_service.dart';
import '../../services/remote_config_service.dart';
import 'auth_controller.dart';

class TaskListController extends GetxController {
  TaskListController({required TaskRepository taskRepository})
    : _repository = taskRepository;

  final TaskRepository _repository;

  final TextEditingController searchController = TextEditingController();
  final Debouncer _searchDebouncer = Debouncer(
    delay: AppConstants.searchDebounce,
  );

  final RxString searchQuery = ''.obs;
  final Rxn<TaskStatus> statusFilter = Rxn<TaskStatus>();
  final Rxn<TaskPriority> priorityFilter = Rxn<TaskPriority>();

  final RxList<TaskModel> tasks = <TaskModel>[].obs;
  final Rxn<TaskSummaryModel> summary = Rxn<TaskSummaryModel>();

  final RxBool isLoading = true.obs;
  final RxBool isLoadingMore = false.obs;
  final RxBool hasMore = true.obs;
  final RxnString errorMessage = RxnString();
  final RxnString pageError = RxnString();
  final RxnString summaryError = RxnString();
  final RxBool isRewardLoading = false.obs;

  final ScrollController scrollController = ScrollController();

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _taskSubscription;
  StreamSubscription<TaskSummaryModel>? _summarySubscription;
  Worker? _profileWorker;
  int _listenerGeneration = 0;
  int _pagesLoaded = 1;
  String _scopeKey = '';
  DocumentSnapshot<Map<String, dynamic>>? _lastDocument;

  bool get hasActiveFilters =>
      searchQuery.value.isNotEmpty ||
      statusFilter.value != null ||
      priorityFilter.value != null;

  AuthController get _auth => Get.find<AuthController>();

  bool get isAdmin => _auth.isAdmin;

  String get _uid => _auth.firebaseUser.value?.uid ?? '';

  String? get _ownerFilter => isAdmin ? null : _uid;

  String get _summaryScopeId =>
      isAdmin ? FirestoreConstants.globalSummaryId : _uid;

  bool canManage(TaskModel task) => _auth.canManage(task.createdBy);

  @override
  void onInit() {
    super.onInit();
    searchController.addListener(_onSearchInputChanged);
    scrollController.addListener(_onScroll);
    _scopeKey = _computeScopeKey();
    _subscribeSummary();
    _watchTasks();
    _profileWorker = ever(_auth.profile, (_) => _onScopeChanged());
  }

  @override
  void onClose() {
    _searchDebouncer.dispose();
    _taskSubscription?.cancel();
    _summarySubscription?.cancel();
    _profileWorker?.dispose();
    searchController.dispose();
    scrollController.dispose();
    super.onClose();
  }

  String _computeScopeKey() => '$_uid|$isAdmin';

  void _onScopeChanged() {
    final key = _computeScopeKey();
    if (key == _scopeKey || _uid.isEmpty) return;
    _scopeKey = key;
    _subscribeSummary();
    _resetAndWatch();
  }

  void _onSearchInputChanged() {
    _searchDebouncer(() {
      final text = searchController.text.trim();
      if (text == searchQuery.value) return;
      searchQuery.value = text;
      _resetAndWatch();
    });
  }

  void clearSearch() {
    _searchDebouncer.cancel();
    searchController.clear();
    if (searchQuery.value.isEmpty) return;
    searchQuery.value = '';
    _resetAndWatch();
  }

  void setStatusFilter(TaskStatus? status) {
    if (statusFilter.value == status) return;
    _searchDebouncer.flush(_applyPendingSearchText);
    statusFilter.value = status;
    _resetAndWatch();
  }

  void setPriorityFilter(TaskPriority? priority) {
    if (priorityFilter.value == priority) return;
    _searchDebouncer.flush(_applyPendingSearchText);
    priorityFilter.value = priority;
    _resetAndWatch();
  }

  void _applyPendingSearchText() {
    searchQuery.value = searchController.text.trim();
  }

  void clearAllFilters() {
    _searchDebouncer.cancel();
    searchController.clear();
    searchQuery.value = '';
    statusFilter.value = null;
    priorityFilter.value = null;
    _resetAndWatch();
  }

  void _watchTasks() {
    _taskSubscription?.cancel();
    final generation = ++_listenerGeneration;

    final limit = _pagesLoaded * AppConstants.pageSize;

    _taskSubscription = _repository
        .watchTasks(
          status: statusFilter.value,
          priority: priorityFilter.value,
          search: searchQuery.value,
          ownerId: _ownerFilter,
          limit: limit,
        )
        .listen(
          (snapshot) {
            if (generation != _listenerGeneration) return;
            final documents = snapshot.docs;
            tasks.assignAll(documents.map(TaskModel.fromDoc));
            if (documents.isNotEmpty) _lastDocument = documents.last;
            hasMore.value =
                documents.length >= limit &&
                _pagesLoaded < AppConstants.maxPages;
            isLoading.value = false;
            errorMessage.value = null;
          },
          onError: (Object error) {
            if (generation != _listenerGeneration) return;
            isLoading.value = false;
            errorMessage.value = ErrorMessages.fromFirestore(error);
          },
        );
  }

  void _subscribeSummary() {
    _summarySubscription?.cancel();
    final scopeId = _summaryScopeId;
    if (scopeId.isEmpty) return;
    _summarySubscription = _repository
        .watchSummary(scopeId)
        .listen(
          (value) {
            summary.value = value;
            summaryError.value = null;
          },
          onError: (Object error) {
            summaryError.value = ErrorMessages.fromFirestore(error);
          },
        );
  }

  void _resetAndWatch() {
    _pagesLoaded = 1;
    _lastDocument = null;
    hasMore.value = true;
    pageError.value = null;
    errorMessage.value = null;
    if (tasks.isEmpty) isLoading.value = true;
    _watchTasks();
  }

  Future<void> refreshTasks() async {
    errorMessage.value = null;
    pageError.value = null;
    summaryError.value = null;
    if (tasks.isEmpty) isLoading.value = true;
    _subscribeSummary();
    _resetAndWatch();
    await _auth.refreshProfile();
  }

  void _onScroll() {
    if (!scrollController.hasClients) return;
    final position = scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 320) {
      loadMore();
    }
  }

  Future<void> loadMore() async {
    if (isLoading.value ||
        isLoadingMore.value ||
        !hasMore.value ||
        pageError.value != null) {
      return;
    }
    final cursor = _lastDocument;
    if (cursor == null) {
      hasMore.value = false;
      return;
    }

    isLoadingMore.value = true;
    pageError.value = null;
    try {
      final nextPage = await _repository.fetchNextPage(
        cursor: cursor,
        status: statusFilter.value,
        priority: priorityFilter.value,
        search: searchQuery.value,
        ownerId: _ownerFilter,
        limit: AppConstants.pageSize,
      );

      if (nextPage.isEmpty) {
        hasMore.value = false;
      } else {
        _pagesLoaded++;
        _watchTasks();
      }
    } catch (error) {
      pageError.value = ErrorMessages.fromFirestore(error);
    } finally {
      isLoadingMore.value = false;
    }
  }

  void retryLoadMore() {
    pageError.value = null;
    loadMore();
  }

  Future<bool> changeStatus(TaskModel task, TaskStatus newStatus) async {
    if (task.status == newStatus) return true;
    if (!canManage(task)) {
      AppSnackbar.error(
        'Not allowed',
        'You can only change the status of your own tasks.',
      );
      return false;
    }

    final index = tasks.indexWhere((item) => item.id == task.id);
    final previous = index == -1 ? task : tasks[index];
    final optimistic = previous.copyWith(
      status: newStatus,
      version: previous.version + 1,
    );
    final previousSummary = summary.value;

    if (index != -1) tasks[index] = optimistic;
    if (previousSummary != null) {
      summary.value = previousSummary.afterStatusChange(
        previous.status,
        newStatus,
      );
    }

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
      final rollbackIndex = tasks.indexWhere((item) => item.id == task.id);
      if (rollbackIndex != -1) tasks[rollbackIndex] = previous;
      summary.value = previousSummary;
      AppSnackbar.error('Status not updated', ErrorMessages.fromAny(error));
      return false;
    }
  }

  Future<bool> deleteTask(TaskModel task) async {
    if (!canManage(task)) {
      AppSnackbar.error('Not allowed', 'You can only delete your own tasks.');
      return false;
    }
    final index = tasks.indexWhere((item) => item.id == task.id);
    final removed = index == -1 ? null : tasks[index];
    final previousSummary = summary.value;

    if (index != -1) tasks.removeAt(index);
    if (previousSummary != null) {
      summary.value = previousSummary.afterDelete(task.status);
    }

    try {
      await _repository.deleteTask(task);
      return true;
    } catch (error) {
      if (removed != null && index != -1) tasks.insert(index, removed);
      summary.value = previousSummary;
      AppSnackbar.error('Delete failed', ErrorMessages.fromAny(error));
      return false;
    }
  }

  Future<void> watchRewardedAd() async {
    final adService = Get.find<AdService>();
    final remoteConfig = Get.find<RemoteConfigService>();

    if (adService.adFreeSession.value) {
      AppSnackbar.info('Already unlocked', 'Ads are off for this session.');
      return;
    }
    if (!remoteConfig.rewardedEnabled) {
      AppSnackbar.info(
        'Reward unavailable',
        'The rewarded ad is disabled right now. Try again later.',
      );
      return;
    }

    isRewardLoading.value = true;
    try {
      final presented = await adService.showRewarded(
        onUserEarnedReward: (reward) {
          adService.grantAdFreeSession();
          AppSnackbar.success(
            'Reward unlocked',
            'Ads are disabled for the rest of this session.',
          );
        },
      );
      if (!presented) {
        AppSnackbar.info(
          'Rewarded ad not ready',
          'No reward was granted. Please try again in a moment.',
        );
      }
    } finally {
      isRewardLoading.value = false;
    }
  }
}
