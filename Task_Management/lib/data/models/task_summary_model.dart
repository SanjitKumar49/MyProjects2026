import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_constants.dart';
import '../../core/enums/enums.dart';

class TaskSummaryModel {
  const TaskSummaryModel({
    this.total = 0,
    this.pending = 0,
    this.inProgress = 0,
    this.completed = 0,
    this.updatedAt,
  });

  final int total;
  final int pending;
  final int inProgress;
  final int completed;
  final DateTime? updatedAt;

  int countFor(TaskStatus status) => switch (status) {
    TaskStatus.todo => pending,
    TaskStatus.inProgress => inProgress,
    TaskStatus.completed => completed,
  };

  factory TaskSummaryModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) return const TaskSummaryModel();
    return TaskSummaryModel(
      total: (data[FirestoreConstants.fTotal] as num?)?.toInt() ?? 0,
      pending: (data[FirestoreConstants.fPending] as num?)?.toInt() ?? 0,
      inProgress: (data[FirestoreConstants.fInProgress] as num?)?.toInt() ?? 0,
      completed: (data[FirestoreConstants.fCompleted] as num?)?.toInt() ?? 0,
      updatedAt: data[FirestoreConstants.fUpdatedAt] is Timestamp
          ? (data[FirestoreConstants.fUpdatedAt] as Timestamp).toDate()
          : null,
    );
  }

  TaskSummaryModel afterStatusChange(TaskStatus from, TaskStatus to) {
    if (from == to) return this;
    return TaskSummaryModel(
      total: total,
      pending:
          pending +
          (from == TaskStatus.todo ? -1 : 0) +
          (to == TaskStatus.todo ? 1 : 0),
      inProgress:
          inProgress +
          (from == TaskStatus.inProgress ? -1 : 0) +
          (to == TaskStatus.inProgress ? 1 : 0),
      completed:
          completed +
          (from == TaskStatus.completed ? -1 : 0) +
          (to == TaskStatus.completed ? 1 : 0),
      updatedAt: updatedAt,
    );
  }

  TaskSummaryModel afterDelete(TaskStatus status) => TaskSummaryModel(
    total: total > 0 ? total - 1 : 0,
    pending: pending + (status == TaskStatus.todo && pending > 0 ? -1 : 0),
    inProgress:
        inProgress +
        (status == TaskStatus.inProgress && inProgress > 0 ? -1 : 0),
    completed:
        completed + (status == TaskStatus.completed && completed > 0 ? -1 : 0),
    updatedAt: updatedAt,
  );
}
