/// Stub implementation for web platform where file I/O is not available.
/// This file is used when dart.library.io is not available (e.g., on web).
library;

/// Stub function that throws an error since file writing is not supported on web.
Future<String> writeTempFile(List<int> bytes) async {
  throw UnsupportedError(
    'File writing is not supported on web platform. '
    'Use data URI or remote URL for audio playback instead.',
  );
}

