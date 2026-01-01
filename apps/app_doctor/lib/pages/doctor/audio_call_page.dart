import 'package:flutter/material.dart';

class AudioCallPage extends StatelessWidget {
  final String consultId;
  final String patientName;

  const AudioCallPage({super.key, required this.consultId, required this.patientName});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Audio call — $patientName')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.call, size: 72, color: Colors.teal),
            const SizedBox(height: 12),
            Text('In audio call with $patientName', style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
            Text('Consult ID: $consultId', style: const TextStyle(color: Colors.black54)),
          ],
        ),
      ),
    );
  }
}
