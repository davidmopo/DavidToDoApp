import 'package:flutter_test/flutter_test.dart';
import 'package:david_to_do_app/providers/todo_provider.dart';
import 'package:david_to_do_app/models/todo.dart';

// Note: import paths above may need adjusting depending on package name; we'll use package-relative imports.

class FakeNotificationService {
  final List<int> scheduled = [];
  final List<int> cancelled = [];

  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    scheduled.add(id);
  }

  Future<void> cancelNotification(int id) async {
    cancelled.add(id);
  }
}

class FakeDatabaseService {
  int _nextId = 1;
  final Map<int, Todo> store = {};

  Future<int> insertTodo(Todo todo) async {
    final id = _nextId++;
    store[id] = Todo(
      id: id,
      title: todo.title,
      isCompleted: todo.isCompleted,
      createdAt: todo.createdAt,
      priority: todo.priority,
      dueDate: todo.dueDate,
    );
    return id;
  }

  Future<List<Todo>> getTodos() async => store.values.toList();

  Future<int> updateTodo(Todo todo) async {
    if (todo.id != null) store[todo.id!] = todo;
    return 1;
  }

  Future<int> deleteTodo(int id) async {
    store.remove(id);
    return 1;
  }
}

void main() {
  test(
    'schedules notification when adding todo with future due date',
    () async {
      final fakeDb = FakeDatabaseService();
      final fakeNotif = FakeNotificationService();
      final provider = TodoProvider(
        databaseService: fakeDb as dynamic,
        notificationService: fakeNotif as dynamic,
      );

      final future = DateTime.now().add(const Duration(minutes: 5));
      await provider.addTodo('Test', dueDate: future);

      // fakeDb assigns id 1
      expect(fakeNotif.scheduled, contains(1));
    },
  );

  test('cancels notification when deleting todo', () async {
    final fakeDb = FakeDatabaseService();
    final fakeNotif = FakeNotificationService();
    final provider = TodoProvider(
      databaseService: fakeDb as dynamic,
      notificationService: fakeNotif as dynamic,
    );

    final future = DateTime.now().add(const Duration(minutes: 5));
    await provider.addTodo('Test', dueDate: future);
    // delete the todo
    final todos = await fakeDb.getTodos();
    expect(todos.length, 1);
    final todo = todos.first;
    await provider.deleteTodo(todo);

    expect(fakeNotif.cancelled, contains(todo.id));
  });

  test('toggle cancels then schedules notification', () async {
    final fakeDb = FakeDatabaseService();
    final fakeNotif = FakeNotificationService();
    final provider = TodoProvider(
      databaseService: fakeDb as dynamic,
      notificationService: fakeNotif as dynamic,
    );

    final future = DateTime.now().add(const Duration(minutes: 5));
    await provider.addTodo('ToggleTest', dueDate: future);
    var todos = await fakeDb.getTodos();
    final todo = todos.first;

    // toggle to complete -> should cancel
    await provider.toggleTodo(todo);
    expect(fakeNotif.cancelled, contains(todo.id));

    // Now toggle again (get updated todo from fakeDb)
    final updated = (await fakeDb.getTodos()).first;
    await provider.toggleTodo(updated);
    expect(fakeNotif.scheduled, contains(updated.id));
  });
}
