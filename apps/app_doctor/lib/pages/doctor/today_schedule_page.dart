import 'package:flutter/material.dart';

class TodaySchedulePage extends StatelessWidget {
  final List<Map<String, dynamic>> consults;

  const TodaySchedulePage({super.key, required this.consults});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Today's schedule")),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: consults.isEmpty
            ? const Center(child: Text('No sessions scheduled for today.'))
            : ListView.separated(
                itemCount: consults.length,
                separatorBuilder: (_, __) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  final c = consults[index];
                  return ListTile(
                    leading: Icon(
                      c['isUrgent'] == true
                          ? Icons.warning_amber_rounded
                          : Icons.video_chat_outlined,
                      color: c['isUrgent'] == true ? Colors.redAccent : Colors.deepPurple,
                    ),
                    title: Text(c['patientName'] ?? ''),
                    subtitle: Text(c['subtitle'] ?? ''),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.pop(context, c),
                  );
                },
              ),
      ),
    );
  }
}