import 'dart:async';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter_webrtc/flutter_webrtc.dart';
// Import the platform-specific permission shim: use the real plugin on IO
// platforms and a lightweight stub on web so the file compiles for web.
import 'webrtc_permission_stub.dart'
    if (dart.library.io) 'webrtc_permission_io.dart';
import 'webrtc_signaling.dart';
import 'webrtc_utils.dart';

// Web-only functionality - using dynamic types and runtime checks
// Conditional imports are handled via kIsWeb checks
// Note: Web-specific code is wrapped in kIsWeb checks to avoid compile errors on non-web platforms

/// WebRTC connection manager
class WebRTCManager {
  RTCPeerConnection? _peerConnection;
  WebRTCSignaling? _signaling;
  RTCVideoRenderer? _localRenderer;
  RTCVideoRenderer? _remoteRenderer;
  MediaStream? _localStream;
  MediaStream? _remoteStream; // Store remote stream for audio playback

  // Web-only: hidden audio element for reliable audio playback
  dynamic _webAudioElement; // Using dynamic for platform compatibility
  bool _disposed = false; // Guard against operations after dispose

  final int callId;
  final bool isVideoCall;
  final Function(String)? onError;
  final Function()? onCallEnded;
  final Function(bool)? onConnectionStateChanged;

  bool _isInitialized = false;
  bool _isMuted = false;
  bool _isVideoEnabled = true;
  bool _isSpeakerEnabled = false;
  bool _errorAlreadyReported = false; // Track if onError was already called
  bool _callEndedSent = false; // Prevent duplicate call-ended messages

  // Track connection states
  RTCPeerConnectionState _peerConnectionState =
      RTCPeerConnectionState.RTCPeerConnectionStateNew;
  RTCIceConnectionState _iceConnectionState =
      RTCIceConnectionState.RTCIceConnectionStateNew;

  WebRTCManager({
    required this.callId,
    this.isVideoCall = true,
    this.onError,
    this.onCallEnded,
    this.onConnectionStateChanged,
  });

  /// Check if WebRTC is supported on current platform
  static bool isPlatformSupported() {
    // Web (Chrome, Safari, Firefox) - supported
    if (kIsWeb) {
      return true;
    }

    // Mobile platforms - supported
    if (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS) {
      return true;
    }

    // Desktop platforms (Windows, macOS, Linux) - not supported by flutter_webrtc
    return false;
  }

  /// Initialize WebRTC connection
  Future<bool> initialize({
    RTCVideoRenderer? localRenderer,
    RTCVideoRenderer? remoteRenderer,
  }) async {
    if (_isInitialized) {
      return true;
    }

    // Check platform support before attempting initialization
    if (!isPlatformSupported()) {
      final platform = kIsWeb
          ? 'web'
          : defaultTargetPlatform.toString().replaceAll('TargetPlatform.', '');
      final errorMsg = 'WebRTC is not supported on $platform. '
          'Please use Chrome browser or mobile app for calls.';
      print('[WebRTC Manager] Platform not supported: $platform');
      onError?.call(errorMsg);
      return false;
    }

    try {
      // Set renderers for video calls, or for audio-only calls on web (for audio playback)
      if (isVideoCall) {
        _localRenderer = localRenderer;
        _remoteRenderer = remoteRenderer;

        // Initialize renderers if provided
        // Note: initialize() can be called multiple times safely
        if (_localRenderer != null) {
          await _localRenderer!.initialize();
        }
        if (_remoteRenderer != null) {
          await _remoteRenderer!.initialize();
        }
      } else if (kIsWeb) {
        // For audio-only calls on web, initialize a hidden remote renderer for audio playback
        // The renderer will handle audio automatically when srcObject is set
        if (remoteRenderer != null) {
          _remoteRenderer = remoteRenderer;
          await _remoteRenderer!.initialize();
          print(
              '[WebRTC] Initialized hidden renderer for audio-only call on web');
        } else {
          // Create our own hidden renderer if none provided
          _remoteRenderer = RTCVideoRenderer();
          await _remoteRenderer!.initialize();
          print('[WebRTC] Created hidden renderer for audio-only call on web');
        }
      }

      // Get ICE servers
      final config = await WebRTCUtils.getPeerConnectionConfiguration();

      // Create peer connection
      _peerConnection = await createPeerConnection(config);

      // Set up event handlers
      _setupPeerConnectionHandlers();

      // Get user media (audio/video)
      await _getUserMedia();

      // Initialize signaling
      _signaling = WebRTCSignaling(
        callId: callId,
        onOffer: _handleOffer,
        onAnswer: _handleAnswer,
        onIceCandidate: _handleIceCandidate,
        onCallEnded: () {
          onCallEnded?.call();
        },
        onCallFailed: () {
          print('[WebRTC] Call failed - media could not be established');
          onError?.call(
              'Call failed: Unable to access microphone. Please check your permissions and try again.');
          onCallEnded?.call();
        },
        onError: (error) {
          onError?.call(error);
        },
      );

      final connected = await _signaling!.connect();
      if (!connected) {
        await dispose();
        return false;
      }

      _isInitialized = true;
      return true;
    } catch (e) {
      print('[WebRTC Manager] Initialize error: $e');
      // Only call onError if it hasn't been called already (e.g., by _getUserMedia)
      if (!_errorAlreadyReported) {
        // Check if error message is already user-friendly (contains common permission keywords)
        final errorString = e.toString().toLowerCase();
        final isUserFriendlyError = errorString.contains('permission') ||
            errorString.contains('microphone') ||
            errorString.contains('camera') ||
            errorString.contains('not allowed') ||
            errorString.contains('notallowederror') ||
            errorString.contains('not found') ||
            errorString.contains('notfounderror') ||
            errorString.contains('not readable') ||
            errorString.contains('notreadableerror') ||
            (errorString.contains('getusermedia') &&
                (errorString.contains('notallowederror') ||
                    errorString.contains('domexception')));

        if (!isUserFriendlyError) {
          // Only show generic error if it's not a permission/media error
          onError?.call('Failed to initialize WebRTC: $e');
        }
      }
      // If it's a user-friendly error, onError was already called by _getUserMedia
      await dispose();
      return false;
    }
  }

  /// Update connection state based on both peer and ICE connection states
  void _updateConnectionState() {
    // Consider connected if either:
    // 1. Peer connection is connected AND ICE connection is connected/completed
    // 2. ICE connection is connected/completed (more reliable indicator)
    final isConnected = (_peerConnectionState ==
                RTCPeerConnectionState.RTCPeerConnectionStateConnected &&
            (_iceConnectionState ==
                    RTCIceConnectionState.RTCIceConnectionStateConnected ||
                _iceConnectionState ==
                    RTCIceConnectionState.RTCIceConnectionStateCompleted)) ||
        (_iceConnectionState ==
                RTCIceConnectionState.RTCIceConnectionStateConnected ||
            _iceConnectionState ==
                RTCIceConnectionState.RTCIceConnectionStateCompleted);

    onConnectionStateChanged?.call(isConnected);

    if (isConnected) {
      print(
          '[WebRTC] Connection established - Peer: ${WebRTCUtils.formatConnectionState(_peerConnectionState)}, ICE: ${WebRTCUtils.formatIceConnectionState(_iceConnectionState)}');
    } else {
      print(
          '[WebRTC] Connection state - Peer: ${WebRTCUtils.formatConnectionState(_peerConnectionState)}, ICE: ${WebRTCUtils.formatIceConnectionState(_iceConnectionState)}');
    }
  }

  /// Set up peer connection event handlers
  void _setupPeerConnectionHandlers() {
    _peerConnection?.onIceCandidate = (RTCIceCandidate candidate) {
      print('[WebRTC] ICE candidate: ${candidate.candidate}');
      _signaling?.sendIceCandidate({
        'candidate': candidate.candidate,
        'sdpMid': candidate.sdpMid,
        'sdpMLineIndex': candidate.sdpMLineIndex,
      });
    };

    _peerConnection?.onConnectionState = (RTCPeerConnectionState state) {
      print(
          '[WebRTC] Connection state: ${WebRTCUtils.formatConnectionState(state)}');
      _peerConnectionState = state;
      _updateConnectionState();
    };

    _peerConnection?.onIceConnectionState = (RTCIceConnectionState state) {
      print(
          '[WebRTC] ICE connection state: ${WebRTCUtils.formatIceConnectionState(state)}');
      _iceConnectionState = state;
      _updateConnectionState();

      // Send media-connected event when ICE connection is established
      if (state == RTCIceConnectionState.RTCIceConnectionStateConnected ||
          state == RTCIceConnectionState.RTCIceConnectionStateCompleted) {
        print(
            '[WebRTC] Media connection established - sending media-connected event');
        _signaling?.sendMediaConnected();
      }
    };

    _peerConnection?.onAddStream = (MediaStream stream) {
      print('[WebRTC] Remote stream added');
      _handleRemoteStream(stream);
    };

    _peerConnection?.onTrack = (RTCTrackEvent event) {
      print('[WebRTC] Track received: ${event.track.kind}');

      // Store remote stream from track event
      if (event.streams.isNotEmpty) {
        _handleRemoteStream(event.streams[0]);
      }
    };
  }

  /// Handle remote stream (audio/video) - web-safe with audio element
  void _handleRemoteStream(MediaStream stream) {
    if (_disposed) return;

    print(
        '[WebRTC] Remote stream received - this indicates connection is working');
    _remoteStream = stream; // Store remote stream for both audio and video

    // If we receive a remote stream, we're definitely connected
    // Update connection state to ensure UI reflects connection
    if (_iceConnectionState !=
            RTCIceConnectionState.RTCIceConnectionStateConnected &&
        _iceConnectionState !=
            RTCIceConnectionState.RTCIceConnectionStateCompleted) {
      // Force update to connected if we have remote stream
      _iceConnectionState =
          RTCIceConnectionState.RTCIceConnectionStateConnected;
      _updateConnectionState();
    }

    // Set remote stream on renderer for video calls, or for audio-only calls on web
    if (_remoteRenderer != null && (isVideoCall || (!isVideoCall && kIsWeb))) {
      try {
        _remoteRenderer!.srcObject = stream;
        if (!isVideoCall && kIsWeb) {
          print(
              '[WebRTC] Set remote stream on hidden renderer for audio-only call on web');
        } else if (isVideoCall) {
          print('[WebRTC] Set remote stream on renderer for video call');
        }
      } catch (e) {
        print('[WebRTC] Error setting remote renderer: $e');
      }
    }

    // Always ensure audio tracks are enabled for both video and audio-only calls
    // This ensures audio works on all platforms (web, Android, iOS)
    stream.getAudioTracks().forEach((track) {
      track.enabled = true;
      print(
          '[WebRTC] Audio track enabled: ${track.id} (video call: $isVideoCall)');
    });

    // Web-only: create hidden audio element and attach stream for reliable playback
    if (kIsWeb) {
      _attachWebAudioElement(stream);
    }
  }

  /// Web-only: Attach MediaStream to hidden HTMLAudioElement for reliable playback
  /// For audio-only calls, we ensure the renderer is set up (it handles audio automatically)
  /// For video calls, the renderer handles both video and audio automatically
  void _attachWebAudioElement(MediaStream stream) {
    if (_disposed || !kIsWeb) return;

    // For audio-only calls, the renderer should be initialized and will handle audio
    // flutter_webrtc's renderer automatically plays audio when srcObject is set
    if (!isVideoCall) {
      if (_remoteRenderer != null && _remoteRenderer!.srcObject == stream) {
        print(
            '[WebRTC] Audio-only call: renderer is set up, audio should play automatically');
        // The renderer's srcObject is already set in _handleRemoteStream
        // flutter_webrtc's renderer will handle audio playback automatically
        return;
      } else {
        print(
            '[WebRTC] Audio-only call: renderer not set up yet, will be handled by renderer initialization');
        return;
      }
    }

    // For video calls, the video renderer handles both video and audio automatically
    // The renderer's srcObject is set in _handleRemoteStream, and audio tracks are enabled
    // No separate audio element needed - the video renderer plays audio through the video element
    if (_remoteRenderer != null && _remoteRenderer!.srcObject == stream) {
      print(
          '[WebRTC] Video call: renderer is set up, audio should play automatically through video renderer');
    } else {
      print(
          '[WebRTC] Video call: renderer will handle audio when stream is attached');
    }
  }

  /// Get user media (audio/video)
  Future<void> _getUserMedia() async {
    try {
      // Request permissions on mobile before accessing media
      if (!kIsWeb) {
        // Request microphone permission (always needed)
        print('[WebRTC] Requesting microphone permission...');
        var micPermission = await Permission.microphone.request();
        print('[WebRTC] Microphone permission status: $micPermission');

        if (!micPermission.isGranted) {
          print(
              '[WebRTC] ERROR: Microphone permission denied - status: $micPermission');
          _errorAlreadyReported = true;
          onError?.call('Microphone permission is required for audio calls. '
              'Please grant microphone access in your device settings and try again.');
          throw Exception('Microphone permission denied');
        }

        print('[WebRTC] Microphone permission granted ✓');

        // Request camera permission for video calls
        if (isVideoCall) {
          print('[WebRTC] Requesting camera permission...');
          var cameraPermission = await Permission.camera.request();
          print('[WebRTC] Camera permission status: $cameraPermission');

          if (!cameraPermission.isGranted) {
            print(
                '[WebRTC] ERROR: Camera permission denied - status: $cameraPermission');
            _errorAlreadyReported = true;
            onError?.call('Camera permission is required for video calls. '
                'Please grant camera access in your device settings and try again.');
            throw Exception('Camera permission denied');
          }

          print('[WebRTC] Camera permission granted ✓');
        }
      }

      // Use flutter_webrtc API for mobile, web API for web
      MediaStream stream;

      if (kIsWeb) {
        // Web: use navigator.mediaDevices.getUserMedia
        final constraints = <String, dynamic>{
          'audio': {
            'echoCancellation': true,
            'noiseSuppression': true,
            'autoGainControl': true,
          },
          if (isVideoCall)
            'video': {
              'facingMode': 'user',
              'width': {'ideal': 1280},
              'height': {'ideal': 720},
            },
        };
        stream = await navigator.mediaDevices.getUserMedia(constraints);
      } else {
        // Mobile (Android/iOS): use flutter_webrtc's getUserMedia
        final constraints = <String, dynamic>{
          'audio': {
            'echoCancellation': true,
            'noiseSuppression': true,
            'autoGainControl': true,
          },
          if (isVideoCall)
            'video': {
              'facingMode': 'user',
              'width': 1280,
              'height': 720,
            },
        };
        stream = await navigator.mediaDevices.getUserMedia(constraints);
      }

      _localStream = stream;

      // Only set srcObject for video renderer if it's a video call
      if (isVideoCall && _localRenderer != null) {
        _localRenderer!.srcObject = _localStream;
      }

      // Add tracks to peer connection
      _localStream?.getTracks().forEach((track) {
        _peerConnection?.addTrack(track, _localStream!);
        print(
            '[WebRTC] Added ${track.kind} track to peer connection: ${track.id}');
      });

      print('[WebRTC] User media obtained successfully ✓');
    } catch (e) {
      print('[WebRTC] ERROR getting user media: $e');

      // Note: We can't send call-failed here because signaling isn't initialized yet
      // The error will be reported via onError callback, and the call should be cancelled
      // by the UI layer when it receives the error

      // Provide user-friendly error messages based on error type
      String errorMessage;
      final errorString = e.toString().toLowerCase();

      if (errorString.contains('notallowederror') ||
          errorString.contains('permission denied') ||
          errorString.contains('not allowed') ||
          (errorString.contains('domexception') &&
              errorString.contains('notallowederror'))) {
        if (isVideoCall) {
          if (kIsWeb) {
            errorMessage =
                'Microphone and camera permissions are required for video calls. '
                'Please grant permissions in your browser settings and try again.';
          } else {
            errorMessage =
                'Microphone and camera permissions are required for video calls. '
                'Please grant permissions in your device settings and try again.';
          }
        } else {
          if (kIsWeb) {
            errorMessage = 'Microphone permission is required for audio calls. '
                'Please grant microphone access in your browser settings and try again.';
          } else {
            errorMessage = 'Microphone permission is required for audio calls. '
                'Please grant microphone access in your device settings and try again.';
          }
        }
      } else if (errorString.contains('notfounderror') ||
          errorString.contains('not found')) {
        if (isVideoCall) {
          errorMessage =
              'Camera or microphone not found. Please check your device connections.';
        } else {
          errorMessage =
              'Microphone not found. Please check your device connections.';
        }
      } else if (errorString.contains('notreadableerror') ||
          errorString.contains('not readable')) {
        errorMessage =
            'Camera or microphone is being used by another application. '
            'Please close other applications and try again.';
      } else if (errorString.contains('overconstrainederror') ||
          errorString.contains('overconstrained')) {
        errorMessage =
            'Your device does not support the required camera/microphone settings.';
      } else {
        errorMessage =
            'Failed to access ${isVideoCall ? "camera/microphone" : "microphone"}: $e';
      }

      _errorAlreadyReported = true;
      onError?.call(errorMessage);
      rethrow;
    }
  }

  /// Create and send offer
  Future<void> createOffer() async {
    try {
      // Message replay in backend handles missed offers, so no delay needed
      final offer = await _peerConnection!.createOffer({
        'offerToReceiveAudio': true,
        'offerToReceiveVideo': isVideoCall,
      });

      await _peerConnection!.setLocalDescription(offer);

      print('[WebRTC] Offer created: type=${offer.type}');

      _signaling?.sendOffer({
        'type': offer.type,
        'sdp': offer.sdp,
      });
    } catch (e) {
      print('[WebRTC] Error creating offer: $e');
      onError?.call('Failed to create offer: $e');
    }
  }

  /// Handle incoming offer
  Future<void> _handleOffer(Map<String, dynamic> message) async {
    try {
      final offerMap = message['offer'] as Map<String, dynamic>;
      final offer = RTCSessionDescription(
        offerMap['sdp'] as String,
        offerMap['type'] as String,
      );

      await _peerConnection!.setRemoteDescription(offer);

      // Create and send answer
      final answer = await _peerConnection!.createAnswer();
      await _peerConnection!.setLocalDescription(answer);

      _signaling?.sendAnswer({
        'type': answer.type,
        'sdp': answer.sdp,
      });

      print('[WebRTC] Answer created and sent');
    } catch (e) {
      print('[WebRTC] Error handling offer: $e');
      onError?.call('Failed to handle offer: $e');
    }
  }

  /// Handle incoming answer
  Future<void> _handleAnswer(Map<String, dynamic> message) async {
    try {
      // Check if connection is already established
      if (_peerConnectionState ==
              RTCPeerConnectionState.RTCPeerConnectionStateConnected ||
          _peerConnectionState ==
              RTCPeerConnectionState.RTCPeerConnectionStateConnecting) {
        print(
            '[WebRTC] Answer received but connection already established, ignoring');
        return;
      }

      final answerMap = message['answer'] as Map<String, dynamic>;
      final answer = RTCSessionDescription(
        answerMap['sdp'] as String,
        answerMap['type'] as String,
      );

      // Check signaling state before setting remote description
      final signalingState = _peerConnection!.signalingState;
      if (signalingState == RTCSignalingState.RTCSignalingStateStable) {
        print(
            '[WebRTC] Answer received but signaling state is already stable, connection may be established');
        // If signaling state is stable, the connection is likely already established
        // Try to set it anyway, but catch the error if it fails
      }

      await _peerConnection!.setRemoteDescription(answer);
      print('[WebRTC] Answer received and set');
    } catch (e) {
      // If error is about wrong state, it's likely a duplicate answer - log but don't show error
      if (e.toString().contains('wrong state') ||
          e.toString().contains('stable')) {
        print(
            '[WebRTC] Answer received but connection already established (duplicate answer ignored)');
        return;
      }
      print('[WebRTC] Error handling answer: $e');
      onError?.call('Failed to handle answer: $e');
    }
  }

  /// Handle ICE candidate
  Future<void> _handleIceCandidate(Map<String, dynamic> message) async {
    try {
      final candidateMap = message['candidate'] as Map<String, dynamic>;
      final candidate = RTCIceCandidate(
        candidateMap['candidate'] as String,
        candidateMap['sdpMid'] as String?,
        candidateMap['sdpMLineIndex'] as int?,
      );

      await _peerConnection!.addCandidate(candidate);
      print('[WebRTC] ICE candidate added');
    } catch (e) {
      print('[WebRTC] Error handling ICE candidate: $e');
      // Don't throw - ICE candidates can fail silently
    }
  }

  /// Toggle mute
  void toggleMute() {
    _isMuted = !_isMuted;
    _localStream?.getAudioTracks().forEach((track) {
      track.enabled = !_isMuted;
    });
  }

  bool get isMuted => _isMuted;

  /// Toggle video
  void toggleVideo() {
    if (!isVideoCall) return;

    _isVideoEnabled = !_isVideoEnabled;
    _localStream?.getVideoTracks().forEach((track) {
      track.enabled = _isVideoEnabled;
    });
  }

  bool get isVideoEnabled => _isVideoEnabled;

  /// Toggle speaker (mobile only)
  void toggleSpeaker() {
    _isSpeakerEnabled = !_isSpeakerEnabled;
    // Speaker control is platform-specific and may require native code
    // For now, this is a placeholder
  }

  bool get isSpeakerEnabled => _isSpeakerEnabled;

  /// Switch camera (video calls only)
  Future<void> switchCamera() async {
    if (!isVideoCall) return;

    try {
      final videoTrack = _localStream?.getVideoTracks().first;
      if (videoTrack != null) {
        await Helper.switchCamera(videoTrack);
      }
    } catch (e) {
      print('[WebRTC] Error switching camera: $e');
    }
  }

  /// End call
  Future<void> endCall() async {
    // Prevent sending call-ended multiple times
    if (_callEndedSent) {
      print('[WebRTC] Call-ended already sent, skipping duplicate');
      await dispose();
      return;
    }

    _callEndedSent = true;
    try {
      await _signaling?.sendCallEnded();
      print('[WebRTC] Call-ended message sent');
    } catch (e) {
      print('[WebRTC] Error sending call-ended: $e');
    }
    await dispose();
  }

  /// Dispose resources
  Future<void> dispose() async {
    if (_disposed) {
      print('[WebRTC Manager] Already disposed, skipping');
      return;
    }
    _disposed = true; // Set flag first to prevent new operations
    _errorAlreadyReported = false; // Reset for potential reuse

    // Stop and dispose local stream tracks
    _localStream?.getTracks().forEach((track) {
      track.enabled = false;
      track.stop();
    });
    await _localStream?.dispose();
    _localStream = null;

    // Stop and dispose remote stream tracks (for audio playback)
    _remoteStream?.getTracks().forEach((track) {
      track.enabled = false;
      track.stop();
    });
    await _remoteStream?.dispose();
    _remoteStream = null;

    // Web-only: remove audio element
    if (kIsWeb && _webAudioElement != null) {
      try {
        // Unset srcObject and remove element (only on web)
        // Using dynamic calls to avoid compile-time errors on non-web platforms
        final element = _webAudioElement as dynamic;
        if (element != null) {
          // Try to set srcObject to null (web-only)
          try {
            element.srcObject = null;
          } catch (_) {}
          try {
            element.pause();
          } catch (_) {}
          try {
            element.remove();
          } catch (_) {}
        }
        print('[WebRTC] Removed web audio element');
      } catch (e) {
        print('[WebRTC] Error cleaning web audio element: $e');
      }
      _webAudioElement = null;
    }

    await _peerConnection?.close();
    _peerConnection = null;

    _signaling?.disconnect();
    _signaling = null;

    // Dispose renderers if they exist (with guards)
    if (_localRenderer != null) {
      try {
        _localRenderer!.srcObject = null;
        await _localRenderer!.dispose();
      } catch (e) {
        print('[WebRTC Manager] Error disposing local renderer: $e');
      }
      _localRenderer = null;
    }

    if (_remoteRenderer != null) {
      try {
        _remoteRenderer!.srcObject = null;
        await _remoteRenderer!.dispose();
      } catch (e) {
        print('[WebRTC Manager] Error disposing remote renderer: $e');
      }
      _remoteRenderer = null;
    }

    _isInitialized = false;
    print('[WebRTC Manager] Disposed');
  }
}
