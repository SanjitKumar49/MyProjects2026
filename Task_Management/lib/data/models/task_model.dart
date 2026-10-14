import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_constants.dart';
import '../../core/enums/enums.dart';

class TaskModel {
  const TaskModel({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    required this.createdBy,
    required this.version,
    this.dueDate,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String description;
  final TaskStatus status;
  final TaskPriority priority;
  final DateTime? dueDate;
  final String createdBy;
  final int version;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isOverdue =>
      dueDate != null &&
      status != TaskStatus.completed &&
      dueDate!.isBefore(DateTime.now());

  Map<String, dynamic> toMap() => <String, dynamic>{
    FirestoreConstants.fTitle: title,
    FirestoreConstants.fDescription: description,
    FirestoreConstants.fStatus: status.value,
    FirestoreConstants.fPriority: priority.value,
    FirestoreConstants.fDueDate: dueDate == null
        ? null
        : Timestamp.fromDate(dueDate!),
    FirestoreConstants.fCreatedBy: createdBy,
    FirestoreConstants.fVersion: version,
  };

  factory TaskModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return TaskModel.fromMap(doc.id, data);
  }

  factory TaskModel.fromMap(String id, Map<String, dynamic> data) {
    return TaskModel(
      id: id,
      title: data[FirestoreConstants.fTitle] as String? ?? '',
      description: data[FirestoreConstants.fDescription] as String? ?? '',
      status: TaskStatus.fromValue(data[FirestoreConstants.fStatus] as String?),
      priority: TaskPriority.fromValue(
        data[FirestoreConstants.fPriority] as String?,
      ),
      dueDate: _toDate(data[FirestoreConstants.fDueDate]),
      createdBy: data[FirestoreConstants.fCreatedBy] as String? ?? '',
      version: (data[FirestoreConstants.fVersion] as num?)?.toInt() ?? 1,
      createdAt: _toDate(data[FirestoreConstants.fCreatedAt]),
      updatedAt: _toDate(data[FirestoreConstants.fUpdatedAt]),
    );
  }

  TaskModel copyWith({
    String? id,
    String? title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    DateTime? dueDate,
    bool clearDueDate = false,
    String? createdBy,
    int? version,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => TaskModel(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    status: status ?? this.status,
    priority: priority ?? this.priority,
    dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
    createdBy: createdBy ?? this.createdBy,
    version: version ?? this.version,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

DateTime? _toDate(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}
