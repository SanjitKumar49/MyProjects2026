library;

enum TaskStatus {
  todo('TODO', 'To Do'),
  inProgress('IN_PROGRESS', 'In Progress'),
  completed('COMPLETED', 'Completed');

  const TaskStatus(this.value, this.label);

  final String value;
  final String label;

  static TaskStatus fromValue(String? value) => TaskStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => TaskStatus.todo,
  );
}

enum TaskPriority {
  low('LOW', 'Low'),
  medium('MEDIUM', 'Medium'),
  high('HIGH', 'High'),
  urgent('URGENT', 'Urgent');

  const TaskPriority(this.value, this.label);

  final String value;
  final String label;

  static TaskPriority fromValue(String? value) =>
      TaskPriority.values.firstWhere(
        (priority) => priority.value == value,
        orElse: () => TaskPriority.medium,
      );
}

enum UserRole {
  admin('admin'),
  member('member');

  const UserRole(this.value);

  final String value;

  static UserRole fromValue(String? value) =>
      value == UserRole.admin.value ? UserRole.admin : UserRole.member;

  bool get isAdmin => this == UserRole.admin;
}
