import 'package:flutter/material.dart';

class MeAxisDashboardScreen extends StatelessWidget {
  const MeAxisDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MeAxis — Dashboard')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.insights, size: 64, color: Colors.blue),
            SizedBox(height: 16),
            Text('Finance module attached ✅'),
            Text('Focus module attached ✅'),
            SizedBox(height: 8),
            Text('Phase 1 scaffold ready'),
          ],
        ),
      ),
    );
  }
}
