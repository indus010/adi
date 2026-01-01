import 'package:flutter/material.dart';

class DoctorStatusPage extends StatelessWidget {
  final String currentStatusKey;

  const DoctorStatusPage({super.key, required this.currentStatusKey});

  @override
  Widget build(BuildContext context) {
    final options = <Map<String, dynamic>>[
      {'key': 'online', 'label': 'Online', 'icon': Icons.check_circle, 'color': Colors.green},
      {'key': 'busy', 'label': 'Busy', 'icon': Icons.do_not_disturb_on, 'color': Colors.orange},
      {'key': 'inSession', 'label': 'In session', 'icon': Icons.medical_services, 'color': Colors.purple},
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Select status')),
      body: ListView.separated(
        itemCount: options.length,
        separatorBuilder: (_, __) => const Divider(height: 0),
        itemBuilder: (context, index) {
          final o = options[index];
          return ListTile(
            leading: Icon(o['icon'], color: o['color']),
            title: Text(o['label']),
            trailing: currentStatusKey == o['key'] ? const Icon(Icons.check) : null,
            onTap: () => Navigator.pop(context, o['key']),
          );
        },
      ),
    );
  }
}