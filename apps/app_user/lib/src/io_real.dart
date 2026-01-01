/// Real implementation for platforms that support dart:io (mobile, desktop).
library;
import 'dart:io';

/// Writes bytes to a temporary file and returns the file path.
/// The file will be automatically cleaned up by the OS when the app closes.
Future<String> writeTempFile(List<int> bytes) async {
  try {
    // Use system temporary directory
    final tempDir = Directory.systemTemp;
    
    // Create a unique temporary file name
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = DateTime.now().microsecondsSinceEpoch % 100000;
    final tempFile = File('${tempDir.path}/audio_${timestamp}_$random.mp3');
    
    // Write bytes to file
    await tempFile.writeAsBytes(bytes);
    
    return tempFile.path;
  } catch (e) {
    throw Exception('Failed to write temporary file: $e');
  }
}

