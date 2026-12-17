import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum Priority {
  low('Низкий'),
  normal('Обычный'),
  high('Высокий');

  const Priority(this.label);
  final String label;
}

enum Filter {
  all('Все'),
  active('Активные'),
  done('Выполненные');

  const Filter(this.label);
  final String label;
}

class Task {
  Task(this.title, this.priority, {DateTime? created, this.done = false})
    : created = created ?? DateTime.now();

  factory Task.fromJson(Map<String, dynamic> json) => Task(
    json['title'] as String,
    Priority.values.byName(json['priority'] as String),
    created: DateTime.parse(json['created'] as String),
    done: json['done'] as bool,
  );

  final DateTime created;
  String title;
  Priority priority;
  bool done;

  Map<String, Object> toJson() => {
    'title': title,
    'priority': priority.name,
    'created': created.toIso8601String(),
    'done': done,
  };
}

class TodoRepository {
  static const _storageKey = 'todo.tasks';

  final _items = <Task>[];
  late final SharedPreferences _preferences;
  Future<void> _pendingWrite = Future<void>.value();

  Future<void> load() async {
    _preferences = await SharedPreferences.getInstance();
    final saved = _preferences.getString(_storageKey);
    if (saved == null) return;

    final records = jsonDecode(saved) as List<dynamic>;
    _items.addAll(
      records.map((record) {
        return Task.fromJson(record as Map<String, dynamic>);
      }).toList(),
    );
  }

  Future<void> persist() {
    final snapshot = jsonEncode(_items);
    final write = _pendingWrite.then((_) async {
      if (!await _preferences.setString(_storageKey, snapshot)) {
        throw StateError('Could not save tasks');
      }
    });
    _pendingWrite = write.then<void>((_) {}, onError: (Object _) {});
    return write;
  }

  Iterable<Task> get items => _items;
  void add(Task task) => _items.insert(0, task);
  void remove(Task task) => _items.remove(task);
  void update(Task task, String title, Priority priority) {
    task.title = title;
    task.priority = priority;
  }

  void toggle(Task task) => task.done = !task.done;
}

class TodoState extends ChangeNotifier {
  final repository = TodoRepository();
  bool saveFailed = false;
  bool _disposed = false;
  Filter filter = Filter.all;
  String query = '';
  int get total => repository.items.length;
  int get completed => repository.items.where((t) => t.done).length;
  List<Task> get visible => repository.items
      .where(
        (t) =>
            (filter == Filter.all || t.done == (filter == Filter.done)) &&
            t.title.toLowerCase().contains(query.trim().toLowerCase()),
      )
      .toList();

  void search(String value) {
    query = value;
    notifyListeners();
  }

  void select(Filter value) {
    filter = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> _persist() async {
    try {
      await repository.persist();
      saveFailed = false;
    } catch (_) {
      saveFailed = true;
    }
    if (!_disposed) notifyListeners();
  }

  void save(Task? task, String title, Priority priority) {
    final clean = title.trim();
    if (clean.isEmpty) return;
    if (task == null) {
      repository.add(Task(clean, priority));
      filter = Filter.all;
      query = '';
    } else {
      repository.update(task, clean, priority);
    }
    notifyListeners();
    _persist();
  }

  void toggle(Task task) {
    repository.toggle(task);
    notifyListeners();
    _persist();
  }

  void remove(Task task) {
    repository.remove(task);
    notifyListeners();
    _persist();
  }
}
