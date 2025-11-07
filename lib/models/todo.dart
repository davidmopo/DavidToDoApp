enum Priority { low, medium, high }

class Todo {
  final int? id;
  String title;
  bool isCompleted;
  DateTime createdAt;
  Priority priority;
  DateTime? dueDate;

  Todo({
    this.id,
    required this.title,
    this.isCompleted = false,
    DateTime? createdAt,
    this.priority = Priority.medium,
    this.dueDate,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'isCompleted': isCompleted ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
      'priority': priority.index,
      'dueDate': dueDate?.toIso8601String(),
    };
  }

  factory Todo.fromMap(Map<String, dynamic> map) {
    return Todo(
      id: map['id'] as int?,
      title: map['title'] as String,
      isCompleted: map['isCompleted'] == 1,
      createdAt: DateTime.parse(map['createdAt'] as String),
      priority: Priority.values[(map['priority'] ?? 1) as int],
      dueDate: map['dueDate'] == null
          ? null
          : DateTime.parse(map['dueDate'] as String),
    );
  }
}
