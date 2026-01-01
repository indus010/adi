// Minimal stub for permission API on web. Always returns granted so that
// web builds (where permission_handler is not available) compile and run.

class PermissionStatus {
  final bool isGranted;
  const PermissionStatus(this.isGranted);
}

class _PermissionSide {
  const _PermissionSide();
  Future<PermissionStatus> request() async => const PermissionStatus(true);
}

class Permission {
  static const _PermissionSide microphone = _PermissionSide();
  static const _PermissionSide camera = _PermissionSide();
}
