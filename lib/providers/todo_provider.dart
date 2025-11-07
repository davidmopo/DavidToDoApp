import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/todo.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

enum SortMode { createdAt, dueDate, priority }

class TodoProvider with ChangeNotifier {
  final DatabaseService _databaseService;
  final NotificationService _notificationService;
  List<Todo> _todos = [];
  String _searchQuery = '';

  // Sorting
  SortMode _sortMode = SortMode.createdAt;

  SortMode get sortMode => _sortMode;

  set sortMode(SortMode mode) {
    _sortMode = mode;
    notifyListeners();
  }

  List<Todo> get todos {
    if (_searchQuery.isEmpty) {
      final list = List<Todo>.from(_todos);
      _sortList(list);
      return list;
    }
    final filtered = _todos
        .where(
          (todo) =>
              todo.title.toLowerCase().contains(_searchQuery.toLowerCase()),
        )
        .toList();
    _sortList(filtered);
    return filtered;
  }

  set searchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  TodoProvider({
    DatabaseService? databaseService,
    NotificationService? notificationService,
  }) : _databaseService = databaseService ?? DatabaseService(),
       _notificationService = notificationService ?? NotificationService();

  Future<void> loadTodos() async {
    _todos = await _databaseService.getTodos();
    notifyListeners();
  }

  Future<void> addTodo(
    String title, {
    Priority priority = Priority.medium,
    DateTime? dueDate,
  }) async {
    final todo = Todo(title: title, priority: priority, dueDate: dueDate);
    final id = await _databaseService.insertTodo(todo);
    _todos.add(
      Todo(
        id: id,
        title: title,
        createdAt: todo.createdAt,
        priority: todo.priority,
        dueDate: todo.dueDate,
      ),
    );
    // schedule notification if there's a due date in the future
    if (dueDate != null && dueDate.isAfter(DateTime.now())) {
      try {
        await _notificationService.scheduleNotification(
          id: id,
          title: 'Todo due: $title',
          body: title,
          scheduledDate: dueDate,
        );
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> toggleTodo(Todo todo) async {
    final updatedTodo = Todo(
      id: todo.id,
      title: todo.title,
      isCompleted: !todo.isCompleted,
      createdAt: todo.createdAt,
      priority: todo.priority,
      dueDate: todo.dueDate,
    );
    await _databaseService.updateTodo(updatedTodo);
    final index = _todos.indexWhere((t) => t.id == todo.id);
    _todos[index] = updatedTodo;
    // cancel notification if marked complete, otherwise schedule if dueDate in future
    if (updatedTodo.isCompleted) {
      try {
        await _notificationService.cancelNotification(updatedTodo.id!);
      } catch (_) {}
    } else if (updatedTodo.dueDate != null &&
        updatedTodo.dueDate!.isAfter(DateTime.now())) {
      try {
        await _notificationService.scheduleNotification(
          id: updatedTodo.id!,
          title: 'Todo due: ${updatedTodo.title}',
          body: updatedTodo.title,
          scheduledDate: updatedTodo.dueDate!,
        );
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> updateTodoTitle(Todo todo, String newTitle) async {
    final updatedTodo = Todo(
      id: todo.id,
      title: newTitle,
      isCompleted: todo.isCompleted,
      createdAt: todo.createdAt,
      priority: todo.priority,
      dueDate: todo.dueDate,
    );
    await updateTodo(updatedTodo);
  }

  // Update full todo (title, priority, dueDate, completed)
  Future<void> updateTodo(Todo todo) async {
    await _databaseService.updateTodo(todo);
    final index = _todos.indexWhere((t) => t.id == todo.id);
    if (index != -1) {
      _todos[index] = todo;
    }
    // reschedule notification for updated dueDate
    if (todo.dueDate != null &&
        todo.dueDate!.isAfter(DateTime.now()) &&
        !todo.isCompleted) {
      try {
        await _notificationService.scheduleNotification(
          id: todo.id!,
          title: 'Todo due: ${todo.title}',
          body: todo.title,
          scheduledDate: todo.dueDate!,
        );
      } catch (_) {}
    } else {
      try {
        await _notificationService.cancelNotification(todo.id!);
      } catch (_) {}
    }
    notifyListeners();
  }

  void _sortList(List<Todo> list) {
    switch (_sortMode) {
      case SortMode.createdAt:
        list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        break;
      case SortMode.dueDate:
        list.sort((a, b) {
          final ad = a.dueDate;
          final bd = b.dueDate;
          if (ad == null && bd == null) return 0;
          if (ad == null) return 1;
          if (bd == null) return -1;
          return ad.compareTo(bd);
        });
        break;
      case SortMode.priority:
        list.sort((a, b) => a.priority.index.compareTo(b.priority.index));
        break;
    }
  }

  // Export todos as CSV and return file path
  Future<String> exportTodosCsv() async {
    final header = 'id,title,isCompleted,priority,dueDate,createdAt';
    final lines = <String>[header];
    for (final t in _todos) {
      final due = t.dueDate?.toIso8601String() ?? '';
      final line =
          '${t.id},"${t.title.replaceAll('"', '""')}",${t.isCompleted ? 1 : 0},${t.priority.index},$due,${t.createdAt.toIso8601String()}';
      lines.add(line);
    }

    final csv = lines.join('\n');
    final dir = await getApplicationDocumentsDirectory();
    final fileName =
        'todos_export_${DateTime.now().toIso8601String().replaceAll(':', '-')}.csv';
    final path = p.join(dir.path, fileName);
    final file = File(path);
    await file.writeAsString(csv);
    return path;
  }

  Future<void> deleteTodo(Todo todo) async {
    await _databaseService.deleteTodo(todo.id!);
    _todos.removeWhere((t) => t.id == todo.id);
    try {
      await _notificationService.cancelNotification(todo.id!);
    } catch (_) {}
    notifyListeners();
  }
}
