import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:david_to_do_app/providers/todo_provider.dart';
import 'package:david_to_do_app/models/todo.dart';
import 'package:david_to_do_app/services/database_service.dart';
import 'package:david_to_do_app/services/notification_service.dart';

// Simple notification service that does nothing
class TestNotificationService implements NotificationService {
  @override
  Future<void> init() async {}
  
  @override
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {}

  @override
  Future<void> cancelNotification(int id) async {}

  @override
  Future<void> cancelAll() async {}
}

// Simple in-memory database service for testing
class TestDatabaseService implements DatabaseService {
  final Map<int, Todo> _store = {};
  int _nextId = 1;

  @override
  Future<Database> get database => throw UnimplementedError();

  @override
  Future<int> insertTodo(Todo todo) async {
    final id = _nextId++;
    _store[id] = Todo(
      id: id,
      title: todo.title,
      isCompleted: todo.isCompleted,
      createdAt: todo.createdAt,
      priority: todo.priority,
      dueDate: todo.dueDate,
    );
    return id;
  }

  @override
  Future<List<Todo>> getTodos() async => _store.values.toList();

  @override
  Future<int> updateTodo(Todo todo) async {
    if (todo.id != null) _store[todo.id!] = todo;
    return 1;
  }

  @override
  Future<int> deleteTodo(int id) async {
    _store.remove(id);
    return 1;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TodoProvider provider;
  late TestDatabaseService testDb;
  late Directory tempDir;
  late DateTime fixedTime;

  setUp(() async {
    testDb = TestDatabaseService();
    provider = TodoProvider(
      databaseService: testDb,
      notificationService: TestNotificationService(),
    );
    fixedTime = DateTime(2025, 11, 7, 12, 0);
    
    // Create a temporary directory for testing
    tempDir = await Directory.systemTemp.createTemp('todo_test_');

    // Setup path_provider mock
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall methodCall) async {
        if (methodCall.method == 'getApplicationDocumentsDirectory') {
          return tempDir.path;
        }
        return null;
      },
    );
  });

  tearDown(() async {
    // Clean up path_provider mock
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      null,
    );
    // Clean up temporary directory
    await tempDir.delete(recursive: true);
  });

  group('CSV Export Tests', () {
    test('exports todos to CSV with correct format', () async {
      // Add test todos
      await provider.addTodo(
        'Test todo 1',
        priority: Priority.high,
        dueDate: fixedTime.add(const Duration(days: 1)),
      );
      await provider.addTodo(
        'Test todo 2',
        priority: Priority.low,
      );
      await provider.addTodo(
        'Test, with "comma" and quotes',
        priority: Priority.medium,
        dueDate: fixedTime.add(const Duration(hours: 2)),
      );

      // Export and verify path
      final exportPath = await provider.exportTodosCsv();
      expect(exportPath, startsWith('${tempDir.path}/todos_export_'));
      expect(exportPath, endsWith('.csv'));

      // Read file content
      final file = File(exportPath);
      expect(await file.exists(), isTrue, reason: 'Export file should exist');
      final content = await file.readAsString();
      final lines = content.split('\n');

      // Verify header
      expect(
        lines[0],
        equals('id,title,isCompleted,priority,dueDate,createdAt'),
        reason: 'CSV header should match expected format',
      );

      // Verify number of lines
      expect(
        lines.length,
        equals(4),
        reason: 'Should have header plus 3 todo entries',
      );

      // Verify special character escaping
      expect(
        lines.any((line) => line.contains('"Test, with ""comma"" and quotes"')),
        isTrue,
        reason: 'CSV should properly escape quotes and commas',
      );

      // Verify todos are correctly formatted
      final todos = await testDb.getTodos();
      for (final todo in todos) {
        expect(
          lines.any((line) {
            final parts = line.split(',');
            return parts.length == 6 &&
                   parts[0] == todo.id.toString() &&
                   parts[2] == (todo.isCompleted ? '1' : '0') &&
                   parts[3] == todo.priority.index.toString();
          }),
          isTrue,
          reason: 'Each todo should be properly formatted in CSV',
        );
      }

      // Verify todo without due date
      final lowPriorityTodo = lines.firstWhere((line) => line.contains('Test todo 2'));
      expect(lowPriorityTodo.split(',')[4], isEmpty);
    });

    test('handles empty todo list', () async {
      final exportPath = await provider.exportTodosCsv();
      final file = File(exportPath);
      expect(await file.exists(), isTrue, reason: 'Export file should exist');
      final content = await file.readAsString();
      final lines = content.split('\n');

      expect(
        lines.length,
        equals(1),
        reason: 'Empty todo list should only have header',
      );
      expect(
        lines[0],
        equals('id,title,isCompleted,priority,dueDate,createdAt'),
        reason: 'Empty CSV should have correct header',
      );
    });

    test('handles todos with special characters', () async {
      await provider.addTodo(
        'Test with, comma',
        priority: Priority.high,
      );
      await provider.addTodo(
        'Test with "quotes"',
        priority: Priority.medium,
      );
      await provider.addTodo(
        'Test with both, "comma and quotes"',
        priority: Priority.low,
      );

      final exportPath = await provider.exportTodosCsv();
      final file = File(exportPath);
      final content = await file.readAsString();
      final lines = content.split('\n');

      expect(
        lines.any((line) => line.contains('"Test with, comma"')),
        isTrue,
        reason: 'Should properly escape commas in title',
      );
      expect(
        lines.any((line) => line.contains('"Test with ""quotes"""')),
        isTrue,
        reason: 'Should properly escape quotes in title',
      );
      expect(
        lines.any((line) => line.contains('"Test with both, ""comma and quotes"""')),
        isTrue,
        reason: 'Should properly escape both commas and quotes in title',
      );
    });
  });
}