// Conditional export: use the real permission_handler on non-web platforms,
// and a small stub on web so the app can compile for web targets.
export 'webrtc_permission_io.dart'
    if (dart.library.html) 'webrtc_permission_stub.dart';
