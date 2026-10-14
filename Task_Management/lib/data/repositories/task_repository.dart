import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/firestore_constants.dart';
import '../../core/enums/enums.dart';
import '../../core/utils/app_exceptions.dart';
import '../models/task_model.dart';
import '../models/task_summary_model.dart';

class TaskRepository {
  TaskRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _tasks =>
      _db.collection(FirestoreConstants.tasks);

  DocumentReference<Map<String, dynamic>> _summaryDoc(String scopeId) =>
      _db.collection(FirestoreConstants.taskSummaries).doc(scopeId);

  Query<Map<String, dynamic>> buildQuery({
    TaskStatus? status,
    TaskPriority? priority,
    String search = '',
    String? ownerId,
    int limit = AppConstants.pageSize,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
  }) {
    Query<Map<String, dynamic>> query = _tasks;

    if (ownerId != null) {
      query = query.where(FirestoreConstants.fCreatedBy, isEqualTo: ownerId);
    }
    if (status != null) {
      query = query.where(FirestoreConstants.fStatus, isEqualTo: status.value);
    }
    if (priority != null) {
      query = query.where(
        FirestoreConstants.fPriority,
        isEqualTo: priority.value,
      );
    }

    final term = search.trim();
    if (term.isNotEmpty) {
      query = query
          .orderBy(FirestoreConstants.fTitle)
          .where(FirestoreConstants.fTitle, isGreaterThanOrEqualTo: term)
          .where(FirestoreConstants.fTitle, isLessThan: '$term\u{f8ff}')
          .limit(limit);
    } else {
      query = query
          .orderBy(FirestoreConstants.fCreatedAt, descending: true)
          .limit(limit);
    }

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }
    return query;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchTasks({
    TaskStatus? status,
    TaskPriority? priority,
    String search = '',
    String? ownerId,
    int limit = AppConstants.pageSize,
  }) => buildQuery(
    status: status,
    priority: priority,
    search: search,
    ownerId: ownerId,
    limit: limit,
  ).snapshots();

  Future<List<DocumentSnapshot<Map<String, dynamic>>>> fetchNextPage({
    required DocumentSnapshot<Map<String, dynamic>> cursor,
    TaskStatus? status,
    TaskPriority? priority,
    String search = '',
    String? ownerId,
    int limit = AppConstants.pageSize,
  }) async {
    final snapshot = await buildQuery(
      status: status,
      priority: priority,
      search: search,
      ownerId: ownerId,
      limit: limit,
      startAfter: cursor,
    ).get();
    return snapshot.docs;
  }

  Future<TaskModel?> getTask(String id) async {
    final doc = await _tasks.doc(id).get();
    if (!doc.exists) return null;
    return TaskModel.fromDoc(doc);
  }

  Stream<TaskSummaryModel> watchSummary(String scopeId) =>
      _summaryDoc(scopeId).snapshots().map(TaskSummaryModel.fromDoc);

  Map<String, dynamic> _createCounters(TaskStatus status) => {
    FirestoreConstants.fTotal: FieldValue.increment(1),
    FirestoreConstants.fPending: FieldValue.increment(
      status == TaskStatus.todo ? 1 : 0,
    ),
    FirestoreConstants.fInProgress: FieldValue.increment(
      status == TaskStatus.inProgress ? 1 : 0,
    ),
    FirestoreConstants.fCompleted: FieldValue.increment(
      status == TaskStatus.completed ? 1 : 0,
    ),
    FirestoreConstants.fUpdatedAt: FieldValue.serverTimestamp(),
  };

  Map<String, dynamic> _deleteCounters(TaskStatus status) => {
    FirestoreConstants.fTotal: FieldValue.increment(-1),
    _counterFor(status): FieldValue.increment(-1),
    FirestoreConstants.fUpdatedAt: FieldValue.serverTimestamp(),
  };

  Future<String> createTask(TaskModel task) async {
    final ref = _tasks.doc();
    final batch = _db.batch();

    batch.set(ref, <String, dynamic>{
      ...task.toMap(),
      FirestoreConstants.fCreatedAt: FieldValue.serverTimestamp(),
      FirestoreConstants.fUpdatedAt: FieldValue.serverTimestamp(),
      FirestoreConstants.fVersion: 1,
    });

    batch.set(
      _summaryDoc(task.createdBy),
      _createCounters(task.status),
      SetOptions(merge: true),
    );
    batch.set(
      _summaryDoc(FirestoreConstants.globalSummaryId),
      _createCounters(task.status),
      SetOptions(merge: true),
    );

    await batch.commit();
    return ref.id;
  }

  Future<void> updateTask({
    required TaskModel task,
    required int expectedVersion,
    required Map<String, dynamic> fields,
    TaskStatus? oldStatus,
    TaskStatus? newStatus,
  }) async {
    final ref = _tasks.doc(task.id);
    final statusChanged =
        oldStatus != null && newStatus != null && oldStatus != newStatus;

    await _db.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) throw const TaskNotFoundException();

      final current = TaskModel.fromDoc(snapshot);
      if (current.version != expectedVersion) {
        throw StaleDataException(
          '"${current.title.trim()}" was updated by someone else '
          '(v${current.version} != v$expectedVersion). '
          'Your change was not applied.',
        );
      }

      transaction.update(ref, <String, dynamic>{
        ...fields,
        FirestoreConstants.fVersion: current.version + 1,
        FirestoreConstants.fUpdatedAt: FieldValue.serverTimestamp(),
      });

      if (statusChanged) {
        final delta = <String, dynamic>{
          _counterFor(oldStatus): FieldValue.increment(-1),
          _counterFor(newStatus): FieldValue.increment(1),
          FirestoreConstants.fUpdatedAt: FieldValue.serverTimestamp(),
        };
        transaction.set(
          _summaryDoc(current.createdBy),
          delta,
          SetOptions(merge: true),
        );
        transaction.set(
          _summaryDoc(FirestoreConstants.globalSummaryId),
          delta,
          SetOptions(merge: true),
        );
      }
    });
  }

  Future<void> deleteTask(TaskModel task) async {
    final batch = _db.batch();
    batch.delete(_tasks.doc(task.id));
    batch.set(
      _summaryDoc(task.createdBy),
      _deleteCounters(task.status),
      SetOptions(merge: true),
    );
    batch.set(
      _summaryDoc(FirestoreConstants.globalSummaryId),
      _deleteCounters(task.status),
      SetOptions(merge: true),
    );
    await batch.commit();
  }

  String _counterFor(TaskStatus status) => switch (status) {
    TaskStatus.todo => FirestoreConstants.fPending,
    TaskStatus.inProgress => FirestoreConstants.fInProgress,
    TaskStatus.completed => FirestoreConstants.fCompleted,
  };
}
