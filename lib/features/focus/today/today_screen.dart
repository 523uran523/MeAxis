import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:meaxis/state/focus_store.dart';
import 'package:meaxis/state/focus_store_today.dart';
import 'package:meaxis/data/models/task.dart';

extension _TaskPriority on Task {
  bool get isHigh =>
      priority == TaskPriority.high || priority == TaskPriority.urgent;
}

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  Widget _buildSection({
    required BuildContext context,
    required String title,
    required List<Task> tasks,
    required Function(Task) onTaskTap,
  }) {
    if (tasks.isEmpty) return const SizedBox.shrink();

    final store = context.read<FocusStore>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[700],
                ),
          ),
        ),
        ...tasks.map(
          (task) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Card(
              elevation: 1,
              child: ListTile(
                leading: Checkbox(
                  value: task.status == TaskStatus.done,
                  onChanged: (value) {
                    if (value == true) {
                      store.completeTask(task);
                    }
                  },
                ),
                title: Text(task.title),
                subtitle: task.description.isNotEmpty ? Text(task.description) : null,
                trailing: (task.priority == TaskPriority.high ||
                        task.priority == TaskPriority.urgent)
                    ? const Icon(Icons.priority_high, color: Colors.red, size: 16)
                    : null,
                onTap: () => onTaskTap(task),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FocusStore>();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (store.overdueTasks.isNotEmpty)
            Container(
              color: Colors.red.shade50,
              child: _buildSection(
                context: context,
                title: '⚠️ Просроченные',
                tasks: store.overdueTasks,
                onTaskTap: (task) => Navigator.of(context).pushNamed(
                  '/task-detail',
                  arguments: task.id,
                ),
              ),
            ),

          _buildSection(
            context: context,
            title: '📅 Сегодня',
            tasks: store.todayTasks,
            onTaskTap: (task) => Navigator.of(context).pushNamed('/task-detail', arguments: task.id),
          ),

          if (store.noDueDateTasks.isNotEmpty)
            _buildSection(
              context: context,
              title: '📌 Без срока',
              tasks: store.noDueDateTasks,
              onTaskTap: (task) => Navigator.of(context).pushNamed('/task-detail', arguments: task.id),
            ),

          if (store.todayRoutines.isNotEmpty)
            _buildSection(
              context: context,
              title: '🔄 Привычки',
              tasks: store.todayRoutines,
              onTaskTap: (task) => Navigator.of(context).pushNamed('/task-detail', arguments: task.id),
            ),

          if (store.tomorrowTasks.isNotEmpty)
            _buildSection(
              context: context,
              title: '➡️ Завтра',
              tasks: store.tomorrowTasks,
              onTaskTap: (task) => Navigator.of(context).pushNamed('/task-detail', arguments: task.id),
            ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
