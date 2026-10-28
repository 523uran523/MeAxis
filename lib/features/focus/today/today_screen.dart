import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../state/focus_store.dart';
import '../../../data/models/task.dart';
import '../../../utils/date_utils.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  Widget _buildSection({
    required BuildContext context,
    required String title,
    required List<Task> tasks,
    required Function(Task) onTaskTap,
  }) {
    if (tasks.isEmpty) return const SizedBox.shrink();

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
                  value: task.status == 'done',
                  onChanged: (value) {
                    context.read<FocusStore>().toggleTaskStatus(task.id, value);
                  },
                ),
                title: Text(task.title),
                subtitle: task.description != null ? Text(task.description!) : null,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (task.priority != null && task.priority! > 1)
                      Icon(
                        Icons.priority_high,
                        color: Colors.red,
                        size: 16,
                      ),
                  ],
                ),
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
          // РАЗДЕЛ 1: Просроченные (красная верхняя полоса)
          if (store.overdueTasks.isNotEmpty)
            Container(
              color: Colors.red.shade50,
              child: _buildSection(
                context: context,
                title: '⚠️ Просроченные',
                tasks: store.overdueTasks,
                onTaskTap: (task) =>
                    Navigator.of(context).pushNamed('/task-detail', arguments: task.id),
              ),
            ),

          // РАЗДЕЛ 2: Сегодня (главное)
          _buildSection(
            context: context,
            title: '📅 Сегодня',
            tasks: store.todayTasks,
            onTaskTap: (task) =>
                Navigator.of(context).pushNamed('/task-detail', arguments: task.id),
          ),

          // РАЗДЕЛ 3: Без даты (но приоритетные)
          if (store.noDueDateTasks.isNotEmpty)
            _buildSection(
              context: context,
              title: '📌 Без срока',
              tasks: store.noDueDateTasks.take(5).toList(),
              onTaskTap: (task) =>
                  Navigator.of(context).pushNamed('/task-detail', arguments: task.id),
            ),

          // РАЗДЕЛ 4: Рутины (привычки на сегодня)
          if (store.todayRoutines.isNotEmpty)
            _buildSection(
              context: context,
              title: '🔄 Привычки',
              tasks: store.todayRoutines,
              onTaskTap: (task) =>
                  Navigator.of(context).pushNamed('/task-detail', arguments: task.id),
            ),

          // РАЗДЕЛ 5: Завтра (для планирования)
          if (store.tomorrowTasks.isNotEmpty)
            _buildSection(
              context: context,
              title: '➡️ Завтра',
              tasks: store.tomorrowTasks.take(3).toList(),
              onTaskTap: (task) =>
                  Navigator.of(context).pushNamed('/task-detail', arguments: task.id),
            ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
