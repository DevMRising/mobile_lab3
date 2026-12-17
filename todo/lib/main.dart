import 'package:flutter/material.dart';

import 'todo.dart';

void main() => runApp(const TodoApp());

class TodoApp extends StatelessWidget {
  const TodoApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Мои задачи',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff5142cd)),
      scaffoldBackgroundColor: const Color(0xfff5f5fb),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    ),
    home: const TodoScreen(),
  );
}

class TodoScreen extends StatefulWidget {
  const TodoScreen({super.key});
  @override
  State<TodoScreen> createState() => _TodoScreenState();
}

class _TodoScreenState extends State<TodoScreen> {
  final state = TodoState();
  late final _loaded = state.repository.load();
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    state.dispose();
    super.dispose();
  }

  Future<void> edit([Task? task]) async {
    final form = GlobalKey<FormState>();
    var priority = task?.priority ?? Priority.normal;
    var title = task?.title ?? '';
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(task == null ? 'Новая задача' : 'Изменить задачу'),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                autofocus: true,
                initialValue: title,
                decoration: const InputDecoration(labelText: 'Название'),
                onChanged: (v) => title = v,
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Введите название' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<Priority>(
                initialValue: priority,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Приоритет'),
                items: [
                  for (final p in Priority.values)
                    DropdownMenuItem(value: p, child: Text(p.label)),
                ],
                onChanged: (p) => priority = p ?? priority,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    if (saved == true && mounted) {
      if (task == null) search.clear();
      state.save(task, title, priority);
    }
  }

  Future<void> remove(Task task) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить задачу?'),
        content: Text(task.title, maxLines: 3, overflow: TextOverflow.ellipsis),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (yes == true && mounted) state.remove(task);
  }

  Widget row(Task task) {
    final date = task.created;
    final color = switch (task.priority) {
      Priority.high => const Color(0xffb52b42),
      Priority.normal => const Color(0xff5044b1),
      Priority.low => const Color(0xff007769),
    };
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Checkbox(value: task.done, onChanged: (_) => state.toggle(task)),
          Expanded(
            child: InkWell(
              onTap: () => edit(task),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: task.done ? Colors.blueGrey : null,
                        decoration: task.done
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      children: [
                        Text(
                          task.priority.label,
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}',
                          style: const TextStyle(color: Colors.blueGrey),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Удалить задачу',
            onPressed: () => remove(task),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _loaded,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Scaffold(
          body: Center(child: Text('Не удалось загрузить задачи')),
        );
      }
      if (snapshot.connectionState != ConnectionState.done) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return _buildTasks();
    },
  );

  Widget _buildTasks() => Scaffold(
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => edit(),
      icon: const Icon(Icons.add),
      label: const Text('Добавить'),
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListenableBuilder(
            listenable: state,
            builder: (context, _) {
              final tasks = state.visible;
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 96),
                children: [
                  const Text(
                    'Мои задачи',
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  if (state.saveFailed)
                    const Text('Не удалось сохранить задачи'),
                  Text('Выполнено ${state.completed} из ${state.total}'),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: state.total == 0 ? 0 : state.completed / state.total,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 22),
                  TextField(
                    controller: search,
                    onChanged: state.search,
                    decoration: InputDecoration(
                      hintText: 'Поиск по названию',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: state.query.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                search.clear();
                                state.search('');
                              },
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final f in Filter.values)
                        ChoiceChip(
                          showCheckmark: false,
                          label: Text(f.label),
                          selected: state.filter == f,
                          onSelected: (_) => state.select(f),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (tasks.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 48),
                      child: Column(
                        children: [
                          Icon(
                            Icons.task_alt,
                            size: 52,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            state.total == 0
                                ? 'Добавьте первую задачу'
                                : 'Нет подходящих задач',
                          ),
                        ],
                      ),
                    ),
                  for (final t in tasks) row(t),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}
