import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import '/state/focus_store.dart';
import '/features/focus/today/today_screen.dart';

class FocusOverviewScreen extends StatelessWidget {
  const FocusOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FocusStore>();
    if (!store.isLoaded) {
      return const Center(child: CupertinoActivityIndicator());
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Tasks: ${store.tasks.length}'),
          const SizedBox(height: 8),
          Text('Projects: ${store.projects.length}'),
          const SizedBox(height: 16),
          // Inline TodayScreen for a quick integration view.
          const Expanded(child: TodayScreen()),
        ],
      ),
    );
  }
}
