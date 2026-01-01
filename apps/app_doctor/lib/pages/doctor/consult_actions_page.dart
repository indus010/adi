import 'package:flutter/material.dart';

class ConsultActionsPage extends StatelessWidget {
  final Map<String, dynamic> consult;

  const ConsultActionsPage({super.key, required this.consult});

  @override
  Widget build(BuildContext context) {
    final actions = <Map<String, String>>[
      {'key': 'accept', 'label': 'Accept & start consult'},
      {'key': 'history', 'label': 'View medical history'},
      {'key': 'notes', 'label': 'Add clinical notes'},
      {'key': 'orders', 'label': 'Order labs/tests'},
      {'key': 'end', 'label': 'End consult'},
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Consult actions')),
      body: ListView.separated(
        itemCount: actions.length,
        separatorBuilder: (_, __) => const Divider(height: 0),
        itemBuilder: (context, index) {
          final a = actions[index];
          return ListTile(
            title: Text(a['label']!),
            onTap: () => Navigator.pop(context, a['key']),
          );
        },
      ),
    );
  }
}