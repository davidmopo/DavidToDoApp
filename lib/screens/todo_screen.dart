import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/todo_provider.dart';
import '../models/todo.dart';
import 'settings_screen.dart';

class TodoScreen extends StatefulWidget {
  const TodoScreen({super.key});

  @override
  State<TodoScreen> createState() => _TodoScreenState();
}

class _TodoScreenState extends State<TodoScreen> {
  final _textController = TextEditingController();
  Priority _dialogPriority = Priority.medium;
  DateTime? _dialogDueDate;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => Provider.of<TodoProvider>(context, listen: false).loadTodos(),
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _showAddTodoDialog() {
    _dialogPriority = Priority.medium;
    _dialogDueDate = null;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Todo'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _textController,
                decoration: const InputDecoration(hintText: 'Enter todo title'),
                autofocus: true,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('Priority:'),
                  const SizedBox(width: 8),
                  DropdownButton<Priority>(
                    value: _dialogPriority,
                    items: Priority.values
                        .map(
                          (p) => DropdownMenuItem(
                            value: p,
                            child: Text(
                              p.name[0].toUpperCase() + p.name.substring(1),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _dialogPriority = v);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text('Due:'),
                  const SizedBox(width: 8),
                  Text(
                    _dialogDueDate == null
                        ? 'No date'
                        : _dialogDueDate!
                              .toLocal()
                              .toIso8601String()
                              .split('T')
                              .first,
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: now,
                        firstDate: DateTime(now.year - 5),
                        lastDate: DateTime(now.year + 5),
                      );
                      if (picked != null)
                        setState(() => _dialogDueDate = picked);
                    },
                    child: const Text('Pick'),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (_textController.text.isNotEmpty) {
                Provider.of<TodoProvider>(context, listen: false).addTodo(
                  _textController.text,
                  priority: _dialogPriority,
                  dueDate: _dialogDueDate,
                );
                _textController.clear();
                Navigator.pop(context);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _showEditTodoDialog(Todo todo) {
    _textController.text = todo.title;
    _dialogPriority = todo.priority;
    _dialogDueDate = todo.dueDate;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Todo'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _textController,
                decoration: const InputDecoration(hintText: 'Enter todo title'),
                autofocus: true,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('Priority:'),
                  const SizedBox(width: 8),
                  DropdownButton<Priority>(
                    value: _dialogPriority,
                    items: Priority.values
                        .map(
                          (p) => DropdownMenuItem(
                            value: p,
                            child: Text(
                              p.name[0].toUpperCase() + p.name.substring(1),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _dialogPriority = v);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text('Due:'),
                  const SizedBox(width: 8),
                  Text(
                    _dialogDueDate == null
                        ? 'No date'
                        : _dialogDueDate!
                              .toLocal()
                              .toIso8601String()
                              .split('T')
                              .first,
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _dialogDueDate ?? now,
                        firstDate: DateTime(now.year - 5),
                        lastDate: DateTime(now.year + 5),
                      );
                      if (picked != null)
                        setState(() => _dialogDueDate = picked);
                    },
                    child: const Text('Pick'),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (_textController.text.isNotEmpty) {
                final updated = Todo(
                  id: todo.id,
                  title: _textController.text,
                  isCompleted: todo.isCompleted,
                  createdAt: todo.createdAt,
                  priority: _dialogPriority,
                  dueDate: _dialogDueDate,
                );
                Provider.of<TodoProvider>(
                  context,
                  listen: false,
                ).updateTodo(updated);
                _textController.clear();
                Navigator.pop(context);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('David To Do App'),
        actions: [
          PopupMenuButton<SortMode>(
            onSelected: (m) =>
                Provider.of<TodoProvider>(context, listen: false).sortMode = m,
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: SortMode.createdAt,
                child: Text('Sort by created'),
              ),
              const PopupMenuItem(
                value: SortMode.dueDate,
                child: Text('Sort by due date'),
              ),
              const PopupMenuItem(
                value: SortMode.priority,
                child: Text('Sort by priority'),
              ),
            ],
            icon: const Icon(Icons.sort),
          ),
          IconButton(
            onPressed: () async {
              final path = await Provider.of<TodoProvider>(
                context,
                listen: false,
              ).exportTodosCsv();
              if (!mounted) return;
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text('Exported to: $path')));
            },
            icon: const Icon(Icons.download),
            tooltip: 'Export CSV',
          ),
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
            icon: const Icon(Icons.settings),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              onChanged: (value) => Provider.of<TodoProvider>(
                context,
                listen: false,
              ).searchQuery = value,
              decoration: InputDecoration(
                hintText: 'Search todos...',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                prefixIcon: const Icon(Icons.search),
              ),
            ),
          ),
        ),
      ),
      body: Consumer<TodoProvider>(
        builder: (context, todoProvider, child) {
          final todos = todoProvider.todos;
          return ListView.builder(
            itemCount: todos.length,
            itemBuilder: (context, index) {
              final todo = todos[index];
              return Dismissible(
                key: Key(todo.id.toString()),
                background: Container(
                  color: Colors.red,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 16),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                direction: DismissDirection.endToStart,
                onDismissed: (direction) {
                  todoProvider.deleteTodo(todo);
                },
                child: ListTile(
                  leading: Checkbox(
                    value: todo.isCompleted,
                    onChanged: (bool? value) {
                      todoProvider.toggleTodo(todo);
                    },
                  ),
                  title: Text(
                    todo.title,
                    style: TextStyle(
                      decoration: todo.isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  subtitle: Text(
                    '${todo.dueDate != null ? todo.dueDate!.toLocal().toIso8601String().split('T').first + ' • ' : ''}${todo.priority.name[0].toUpperCase() + todo.priority.name.substring(1)}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () => _showEditTodoDialog(todo),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddTodoDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}
