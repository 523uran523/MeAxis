import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../state/focus_store.dart';
import '../../../data/models/task.dart';

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  late TextEditingController _taskController;
  String? _selectedProjectId;
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _taskController = TextEditingController();
  }

  @override
  void dispose() {
    _taskController.dispose();
    super.dispose();
  }

  void _addInboxTask(BuildContext context, FocusStore store) {
    if (_taskController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Напиши задачу')),
      );
      return;
    }

    final task = Task(
      id: newId(),
      title: _taskController.text.trim(),
      description: null,
      status: 'queue',
      priority: 1,
      deadline: null,
      projectId: null,
      tags: [],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      deletedAt: null,
      archived: false,
    );

    store.addTask(task);

    _taskController.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Добавлено в Inbox'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _showPlanDialog(BuildContext context, FocusStore store, Task task) async {
    _selectedProjectId = task.projectId;
    _selectedDate = task.deadline;

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Распланировать'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Выбор проекта
              DropdownButton<String>(
                isExpanded: true,
                value: _selectedProjectId,
                hint: const Text('Проект (необязательно)'),
                items: [
                  const DropdownMenuItem<String>(
                    value: null,
                    child: Text('Без проекта'),
                  ),
                  ...store.projects.map((p) {
                    return DropdownMenuItem<String>(
                      value: p.id,
                      child: Text(p.name),
                    );
                  }),
                ],
                onChanged: (value) {
                  setState(() => _selectedProjectId = value);
                },
              ),
              const SizedBox(height: 12),
              // Выбор даты
              ListTile(
                title: Text(_selectedDate != null
                    ? _formatTaskDate(_selectedDate!)
                    : 'Выбери дату'),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate ?? DateTime.now(),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (date != null) {
                    setState(() => _selectedDate = date);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () {
                final updatedTask = task.copyWith(
                  projectId: _selectedProjectId,
                  deadlineAt: _selectedDate,
                );
                store.updateTask(updatedTask);
                Navigator.pop(context);
              },
              child: const Text('Сохранить'),
            ),
          ],
        );
      },
    );

    // Clean up
    _selectedProjectId = null;
    _selectedDate = null;
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FocusStore>();

    return Column(
      children: [
        // БЫСТРЫЙ ЗАХВАТ (≤3 касания)
        Padding(
          padding: const EdgeInsets.all(16),
          child: Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _taskController,
                      decoration: InputDecoration(
                        hintText: 'Быстро напиши идею...',
                        border: InputBorder.none,
                        prefixIcon: Icon(Icons.lightbulb_outline, color: Colors.amber),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () => _addInboxTask(context, store),
                    icon: const Icon(Icons.add),
                    label: const Text('Добавить'),
                  ),
                ],
              ),
            ),
          ),
        ),

        // ИНСТРУКЦИЯ
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Здесь захватываются все задачи без проекта и даты. Распланируй их потом.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ),

        // СПИСОК ВХОДЯЩИХ ЗАДАЧ
        Expanded(
          child: store.tasks.where((t) => t.projectId == null && t.deadlineAt == null).toList().isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.inbox_outlined,
                        size: 64,
                        color: Colors.grey[300],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Inbox пустой',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Добавь задачи сверху',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: store.tasks.where((t) => t.projectId == null && t.deadlineAt == null).toList().length,
                  itemBuilder: (context, index) {
                    final task = store.tasks.where((t) => t.projectId == null && t.deadlineAt == null).toList()[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Card(
                        elevation: 1,
                        child: ListTile(
                          title: Text(task.title),
                          subtitle: task.description != null
                              ? Text(task.description!)
                              : null,
                          trailing: PopupMenuButton<String>(
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: 'plan',
                                child: Row(
                                  children: [
                                    Icon(Icons.calendar_today, size: 16),
                                    const SizedBox(width: 8),
                                    const Text('Распланировать'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'achieve',
                                child: Row(
                                  children: [
                                    Icon(Icons.check, size: 16),
                                    const SizedBox(width: 8),
                                    const Text('Выполнено'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(Icons.delete, size: 16, color: Colors.red),
                                    const SizedBox(width: 8),
                                    const Text('Удалить', style: TextStyle(color: Colors.red)),
                                  ],
                                ),
                              ),
                            ],
                            onSelected: (value) {
                              if (value == 'plan') {
                                _showPlanDialog(context, store, task);
                              } else if (value == 'achieve') {
                                store.completeTask(task);
                              } else if (value == 'delete') {
                                store.deleteTask(task.id);
                              }
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

String _formatTaskDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
}

