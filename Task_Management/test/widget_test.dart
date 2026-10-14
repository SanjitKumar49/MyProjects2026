import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_management/core/enums/enums.dart';
import 'package:task_management/core/utils/debouncer.dart';
import 'package:task_management/core/utils/validators.dart';
import 'package:task_management/data/models/task_model.dart';
import 'package:task_management/data/models/task_summary_model.dart';

void main() {
  group('Validators', () {
    test('email accepts valid addresses', () {
      expect(Validators.email('jane.doe+test@example.com'), isNull);
    });

    test('email rejects invalid addresses', () {
      expect(Validators.email('not-an-email'), isNotNull);
      expect(Validators.email(''), isNotNull);
    });

    test('password requires at least 6 characters', () {
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });

    test('confirm password must match', () {
      expect(Validators.confirmPassword('abc123', 'abc123'), isNull);
      expect(Validators.confirmPassword('abc124', 'abc123'), isNotNull);
    });
  });

  group('Debouncer', () {
    test('runs once after the delay and cancels previous calls', () {
      fakeAsync((async) {
        final debouncer = Debouncer(delay: const Duration(milliseconds: 400));
        var calls = 0;

        debouncer(() => calls++);
        async.elapse(const Duration(milliseconds: 200));
        debouncer(() => calls++);
        async.elapse(const Duration(milliseconds: 200));
        expect(calls, 0, reason: 'still inside the debounce window');

        async.elapse(const Duration(milliseconds: 250));
        expect(calls, 1, reason: 'only the last call is executed');
      });
    });

    test('cancel prevents execution', () {
      fakeAsync((async) {
        final debouncer = Debouncer();
        var calls = 0;
        debouncer(() => calls++);
        debouncer.cancel();
        async.elapse(const Duration(seconds: 1));
        expect(calls, 0);
      });
    });
  });

  group('TaskModel', () {
    test('de-serialises Firestore values and defaults unknown enums', () {
      final task = TaskModel.fromMap('id1', {
        'title': 'Write tests',
        'description': 'cover the core logic',
        'status': 'IN_PROGRESS',
        'priority': 'URGENT',
        'createdBy': 'uid1',
        'version': 4,
      });

      expect(task.status, TaskStatus.inProgress);
      expect(task.priority, TaskPriority.urgent);
      expect(task.version, 4);
      expect(task.dueDate, isNull);
    });

    test('copyWith keeps the previous version unless changed', () {
      const task = TaskModel(
        id: 'id1',
        title: 't',
        description: 'd',
        status: TaskStatus.todo,
        priority: TaskPriority.low,
        createdBy: 'uid1',
        version: 2,
      );
      expect(task.copyWith(status: TaskStatus.completed).version, 2);
      expect(task.copyWith(version: 3).version, 3);
    });
  });

  group('TaskSummaryModel', () {
    test('status change moves one task between counters', () {
      const summary = TaskSummaryModel(
        total: 5,
        pending: 3,
        inProgress: 1,
        completed: 1,
      );

      final moved = summary.afterStatusChange(
        TaskStatus.todo,
        TaskStatus.completed,
      );

      expect(moved.total, 5);
      expect(moved.pending, 2);
      expect(moved.inProgress, 1);
      expect(moved.completed, 2);
    });

    test('delete decrements the total and the matching counter', () {
      const summary = TaskSummaryModel(total: 2, pending: 1, inProgress: 1);

      final afterDelete = summary.afterDelete(TaskStatus.inProgress);

      expect(afterDelete.total, 1);
      expect(afterDelete.inProgress, 0);
      expect(afterDelete.pending, 1);
    });
  });
}
