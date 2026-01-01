// import 'package:flutter/material.dart';
// import 'package:common/api/api_client.dart';
// import 'package:common/widgets/widgets.dart';
// import 'package:just_audio/just_audio.dart';
// import 'package:audio_session/audio_session.dart';
// import 'package:flutter/services.dart' show rootBundle;
// import 'package:flutter/foundation.dart' show kIsWeb;
// import '../src/io_stub.dart' if (dart.library.io) '../src/io_real.dart' as platform_io;
// import '../l10n/app_localizations.dart';
// import '../widgets/localized_widget_mixin.dart';

// class MusicPage extends StatefulWidget {
//   const MusicPage({super.key});

//   @override
//   State<MusicPage> createState() => _MusicPageState();
// }

// class _MusicPageState extends State<MusicPage> with LocalizedWidgetMixin {
//   final ApiClient _api = ApiClient();
//   late final AudioPlayer _player;

//   bool _loading = true;
//   String? _error;
//   MusicTracksResponse? _response;
//   String? _playingTrackId;

//   @override
//   void initState() {
//     super.initState();
//     _player = AudioPlayer();
//     _initAudioSession();
//     _loadTracks();
//   }

//   Future<void> _initAudioSession() async {
//     try {
//       final session = await AudioSession.instance;
//       await session.configure(const AudioSessionConfiguration.music());
//     } catch (_) {}
//   }

//   /// Quick debug helper: try playing a known remote MP3 to determine whether
//   /// playback works at all on this device/build. The debug AppBar button
//   /// triggers this.
//   Future<void> _testRemotePlayback() async {
//     const testUrl = 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3';
//     try {
//       print('[MUSIC-TEST] setting remote URL: $testUrl');
//       await _player.setUrl(testUrl);
//       await _player.play();
//       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Playing remote test audio...')));
//     } catch (err, st) {
//       print('[MUSIC-TEST] error: $err');
//       print(st);
//       showErrorSnackBar(context, 'Test playback failed: $err');
//     }
//   }

//   Future<void> _loadTracks() async {
//     setState(() {
//       _loading = true;
//       _error = null;
//     });

//     try {
//       final response = await _api.fetchMusicTracks();
//       if (!mounted) return;

//       final fallback = _demoTracksResponse();
//       setState(() {
//         _response = (response.tracks.isEmpty) ? fallback : response;
//         _loading = false;
//       });
//     } catch (e) {
//       if (!mounted) return;
//       setState(() {
//         _error = 'Failed to load tracks.';
//         _loading = false;
//       });
//     }
//   }

//   void _toggleTrack(MusicTrackItem track) {
//     final id = track.id.toString();

//     /// Pause/resume same track
//     if (_playingTrackId == id) {
//       if (_player.playing) {
//         _player.pause();
//       } else {
//         _player.play();
//       }
//       setState(() {});
//       return;
//     }

//     _playingTrackId = id;

//     /// Inform server (non-blocking)
//     _api.registerPlayedTrack(
//       title: track.title,
//       description: track.description,
//       durationSeconds: track.durationSeconds,
//       audioUrl: track.audioUrl,
//       mood: track.mood,
//       thumbnail: track.thumbnail,
//     );

//     // Play either a remote URL or a bundled asset depending on audioUrl.
//     // Verify bundled asset exists before calling setAsset so we can show a
//     // clearer error message in logs.
//     () async {
//       final url = track.audioUrl.trim();
//       try {
//         // On web, bundled assets must be requested via URL (they are served
//         // from /assets/...), so treat them like URLs. On mobile/desktop we
//         // prefer setAsset for efficiency.
//         if (url.toLowerCase().startsWith('http') || kIsWeb) {
//           // For web, resolve asset-relative paths to absolute URLs so the
//           // browser can fetch them from the dev server (e.g. http://localhost:xxxx/assets/...).
//           final webUrl = url.toLowerCase().startsWith('http')
//               ? url
//               : Uri.base.resolve(url).toString();
//           print('[MUSIC] playing remote/web URL: $webUrl');
//           await _player.setUrl(webUrl);
//         } else {
//           print('[MUSIC] checking bundled asset: $url');
//           // Confirm asset exists in bundle; this throws if missing
//           try {
//             await rootBundle.load(url);
//           } catch (e) {
//             throw StateError('Asset not found: $url');
//           }
//           print('[MUSIC] setting asset: $url');

//           // Try the normal setAsset first. If that fails (some platforms
//           // or file codecs), fall back to loading bytes and playing via a
//           // data URI using setUrl.
//           try {
//             await _player.setAsset(url);
//           } catch (assetErr) {
//             print('[MUSIC] setAsset failed, attempting data-uri fallback: $assetErr');
//             final bytes = (await rootBundle.load(url)).buffer.asUint8List();
//             // Try data URI fallback first
//             try {
//               final dataUri = Uri.dataFromBytes(bytes, mimeType: 'audio/mpeg').toString();
//               await _player.setUrl(dataUri);
//             } catch (fallbackErr) {
//               print('[MUSIC] data-uri fallback failed: $fallbackErr');
//               // As a last resort on non-web platforms, write bytes to a temp
//               // file and play from file path.
//                 try {
//                   final tmpPath = await platform_io.writeTempFile(bytes);
//                   print('[MUSIC] attempting setFilePath on $tmpPath');
//                   await _player.setFilePath(tmpPath);
//                 } catch (fileErr) {
//                   print('[MUSIC] file fallback failed: $fileErr');
//                   rethrow;
//                 }
//             }
//           }
//         }

//         await _player.play();
//       } catch (err, st) {
//         // Log detailed error to help debugging
//         print('[MUSIC] Playback error for "${track.title}": $err');
//         print(st);
//         showErrorSnackBar(context, 'Unable to play "${track.title}"');
//         setState(() {
//           _playingTrackId = null;
//         });
//       }
//     }();
//   }

//   @override
//   Widget build(BuildContext context) {
//     final tracks = _response?.tracks ?? const <MusicTrackItem>[];

//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Calm Music'),
//         actions: [
//           // Debug button to quickly test remote playback (useful to
//           // determine whether playback works at all on this device).
//           IconButton(
//             tooltip: 'Debug play remote',
//             icon: const Icon(Icons.bug_report),
//             onPressed: _testRemotePlayback,
//           ),
//         ],
//       ),
//       body: RefreshIndicator(
//         onRefresh: () => _loadTracks(),
//         child: ListView(
//           padding: const EdgeInsets.all(16),
//           children: [
//             _buildHeader(),

//             const SizedBox(height: 16),

//             if (_loading)
//               const Center(child: CircularProgressIndicator())
//             else if (_error != null)
//               _ErrorState(message: _error!, onRetry: _loadTracks)
//             else if (tracks.isEmpty)
//               const _EmptyState(message: 'No music tracks found.')
//             else ...[
//               ...tracks.map(
//                 (track) => _MusicTrackTile(
//                   track: track,
//                   playingId: _playingTrackId,
//                   onToggle: _toggleTrack,
//                 ),
//               ),
//               const SizedBox(height: 10),
//             ],
//           ],
//         ),
//       ),
//     );
//   }

//   /// ONLY "ALL" mood kept
//   MusicTracksResponse _demoTracksResponse() {
//     final demo = [
//       MusicTrackItem(
//         id: 1001,
//         title: 'Flute Meditation',
//         description: 'Soothing Himalayan flute music',
//         durationSeconds: 330,
//         durationFormatted: '19:18',
//         audioUrl: 'assets/images/music/flute.mp3.mp3',
//         mood: 'All',
//         thumbnail: '',
//       ),
//       MusicTrackItem(
//         id: 1002,
//         title: 'Forest Sounds',
//         description: 'Forest ambient sounds',
//         durationSeconds: 290,
//         durationFormatted: '08:37',
//         audioUrl: 'assets/images/music/forest.mp3.mp3',
//         mood: 'All',
//         thumbnail: '',
//       ),
//       MusicTrackItem(
//         id: 1003,
//         title: 'Om Chanting',
//         description: 'Deep Om chanting ambiance',
//         durationSeconds: 360,
//         durationFormatted: '30:54',
//         audioUrl: 'assets/images/music/om.mp3.mp3',
//         mood: 'All',
//         thumbnail: '',
//       ),
//     ];

//     return MusicTracksResponse(
//       tracks: demo,
//       moods: const ['All'], // âœ” only ALL
//       count: demo.length,
//     );
//   }

//   @override
//   void dispose() {
//     _player.dispose();
//     super.dispose();
//   }

//   Widget _buildHeader() {
//     return Card(
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Row(
//           children: const [
//             Icon(Icons.music_note, size: 40),
//             SizedBox(width: 12),
//             Expanded(
//               child: Text(
//                 'Relax instantly with calm and ambient music.',
//                 style: TextStyle(fontSize: 16),
//               ),
//             )
//           ],
//         ),
//       ),
//     );
//   }
// }

// class _MusicTrackTile extends StatelessWidget {
//   const _MusicTrackTile({
//     required this.track,
//     required this.playingId,
//     required this.onToggle,
//   });

//   final MusicTrackItem track;
//   final String? playingId;
//   final void Function(MusicTrackItem) onToggle;

//   @override
//   Widget build(BuildContext context) {
//     final isPlaying = playingId == track.id.toString();

//     return Card(
//       margin: const EdgeInsets.only(bottom: 12),
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//       child: ListTile(
//         leading: Icon(isPlaying ? Icons.equalizer : Icons.library_music),
//         title: Text(track.title),
//         subtitle: Text(track.durationFormatted),
//         trailing: IconButton(
//           icon: Icon(
//             isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
//             size: 32,
//           ),
//           onPressed: () => onToggle(track),
//         ),
//         onTap: () => onToggle(track),
//       ),
//     );
//   }
// }

// class _ErrorState extends StatelessWidget {
//   const _ErrorState({required this.message, required this.onRetry});

//   final String message;
//   final VoidCallback onRetry;

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       children: [
//         const Icon(Icons.error, size: 40, color: Colors.red),
//         const SizedBox(height: 10),
//         Text(message, textAlign: TextAlign.center),
//         TextButton.icon(
//           onPressed: onRetry,
//           icon: const Icon(Icons.refresh),
//           label: const Text('Retry'),
//         )
//       ],
//     );
//   }
// }

// class _EmptyState extends StatelessWidget {
//   const _EmptyState({required this.message});

//   final String message;

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       children: [
//         const Icon(Icons.music_off, size: 40, color: Colors.grey),
//         const SizedBox(height: 8),
//         Text(message, textAlign: TextAlign.center),
//       ],
//     );
//   }
// }



import 'package:flutter/material.dart';
import 'package:common/api/api_client.dart';
import 'package:common/widgets/widgets.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/foundation.dart' show kIsWeb;
import '../src/io_stub.dart' if (dart.library.io) '../src/io_real.dart' as platform_io;

class MusicPage extends StatefulWidget {
  const MusicPage({super.key});

  @override
  State<MusicPage> createState() => _MusicPageState();
}

class _MusicPageState extends State<MusicPage> {
  final ApiClient _api = ApiClient();
  late final AudioPlayer _player;

  bool _loading = true;
  String? _error;
  MusicTracksResponse? _response;
  String? _playingTrackId;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    _initAudioSession();
    _loadTracks();
    _setupPlayerListener();
  }

  void _setupPlayerListener() {
    _player.playingStream.listen((playing) {
      if (mounted) {
        setState(() {
          _isPlaying = playing;
        });
      }
    });

    // Listen for when playback completes
    _player.playerStateStream.listen((state) {
      if (mounted && state.processingState == ProcessingState.completed) {
        setState(() {
          _isPlaying = false;
          // Optionally clear _playingTrackId when track completes
          // _playingTrackId = null;
        });
      }
    });
  }

  Future<void> _initAudioSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
    } catch (_) {}
  }

  /// Quick debug helper: try playing a known remote MP3 to determine whether
  /// playback works at all on this device/build. The debug AppBar button
  /// triggers this.
  Future<void> _testRemotePlayback() async {
    const testUrl = 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3';
    try {
      print('[MUSIC-TEST] setting remote URL: $testUrl');
      await _player.setUrl(testUrl);
      await _player.play();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Playing remote test audio...')));
    } catch (err, st) {
      print('[MUSIC-TEST] error: $err');
      print(st);
      showErrorSnackBar(context, 'Test playback failed: $err');
    }
  }

  Future<void> _loadTracks() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await _api.fetchMusicTracks();
      if (!mounted) return;

      final fallback = _demoTracksResponse();

      // Debug logging: print how many tracks the server returned and their
      // titles so we can quickly determine whether the backend API is
      // returning the newly added tracks or not.
      try {
        final titles = response.tracks.map((t) => t.title).join(', ');
        print('[MUSIC] server returned ${response.tracks.length} tracks: $titles');
      } catch (_) {
        print('[MUSIC] server returned ${response.tracks.length} tracks (titles unavailable)');
      }

      final useFallback = response.tracks.isEmpty;
      if (useFallback) {
        print('[MUSIC] using demo fallback tracks because server returned an empty list.');
      } else {
        print('[MUSIC] using server-provided tracks.');
      }

      // If the server returned some tracks but not the demo ones the user
      // expects, merge missing demo tracks into the displayed list. This
      // is a small, non-destructive client-side fallback so users see
      // Forest/Focus while backend data is being fixed.
      MusicTracksResponse finalResponse;
      if (useFallback) {
        finalResponse = fallback;
      } else {
        finalResponse = () {
          final serverTracks = List<MusicTrackItem>.from(response.tracks);
          final existingTitles = serverTracks.map((t) => t.title.toLowerCase()).toSet();
          for (final demo in fallback.tracks) {
            if (!existingTitles.contains(demo.title.toLowerCase())) {
              serverTracks.add(demo);
            }
          }
          final mergedMoods = <String>{...response.moods};
          mergedMoods.addAll(fallback.moods);
          return MusicTracksResponse(
            tracks: serverTracks,
            moods: mergedMoods.toList(growable: false),
            count: serverTracks.length,
          );
        }();
        print('[MUSIC] final merged track count: ${finalResponse.tracks.length}');
      }

      setState(() {
        _response = finalResponse;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load tracks.';
        _loading = false;
      });
    }
  }

  void _toggleTrack(MusicTrackItem track) {
    final id = track.id.toString();

    /// Pause/resume same track
    if (_playingTrackId == id) {
      if (_player.playing) {
        _player.pause();
        setState(() {
          _isPlaying = false;
        });
      } else {
        _player.play();
        setState(() {
          _isPlaying = true;
        });
      }
      return;
    }

    // Stop current track if playing a different one
    if (_playingTrackId != null && _player.playing) {
      _player.stop();
    }

    setState(() {
    _playingTrackId = id;
      _isPlaying = false; // Will be set to true when playback starts
    });

    /// Inform server (non-blocking)
    _api.registerPlayedTrack(
      title: track.title,
      description: track.description,
      durationSeconds: track.durationSeconds,
      audioUrl: track.audioUrl,
      mood: track.mood,
      thumbnail: track.thumbnail,
    );

    // Play either a remote URL or a bundled asset depending on audioUrl.
    // Verify bundled asset exists before calling setAsset so we can show a
    // clearer error message in logs.
    () async {
      final url = track.audioUrl.trim();
      try {
        // On web, bundled assets must be requested via URL (they are served
        // from /assets/...), so treat them like URLs. On mobile/desktop we
        // prefer setAsset for efficiency.
        if (url.toLowerCase().startsWith('http') || kIsWeb) {
          // For web, resolve asset-relative paths to absolute URLs so the
          // browser can fetch them from the dev server (e.g. http://localhost:xxxx/assets/...).
          final webUrl = url.toLowerCase().startsWith('http')
              ? url
              : Uri.base.resolve(url).toString();
          print('[MUSIC] playing remote/web URL: $webUrl');
          await _player.setUrl(webUrl);
        } else {
          print('[MUSIC] checking bundled asset: $url');
          // Confirm asset exists in bundle; this throws if missing
          try {
            await rootBundle.load(url);
          } catch (e) {
            throw StateError('Asset not found: $url');
          }
          print('[MUSIC] setting asset: $url');

          // Try the normal setAsset first. If that fails (some platforms
          // or file codecs), fall back to loading bytes and playing via a
          // data URI using setUrl.
          try {
            await _player.setAsset(url);
          } catch (assetErr) {
            print('[MUSIC] setAsset failed, attempting data-uri fallback: $assetErr');
            final bytes = (await rootBundle.load(url)).buffer.asUint8List();
            // Try data URI fallback first
            try {
              final dataUri = Uri.dataFromBytes(bytes, mimeType: 'audio/mpeg').toString();
              await _player.setUrl(dataUri);
            } catch (fallbackErr) {
              print('[MUSIC] data-uri fallback failed: $fallbackErr');
              // As a last resort on non-web platforms, write bytes to a temp
              // file and play from file path.
                try {
                  final tmpPath = await platform_io.writeTempFile(bytes);
                  print('[MUSIC] attempting setFilePath on $tmpPath');
                  await _player.setFilePath(tmpPath);
                } catch (fileErr) {
                  print('[MUSIC] file fallback failed: $fileErr');
                  rethrow;
                }
            }
          }
        }

        await _player.play();
        if (mounted) {
          setState(() {
            _isPlaying = true;
          });
        }
      } catch (err, st) {
        // Log detailed error to help debugging
        print('[MUSIC] Playback error for "${track.title}": $err');
        print(st);
        showErrorSnackBar(context, 'Unable to play "${track.title}"');
        if (mounted) {
        setState(() {
          _playingTrackId = null;
            _isPlaying = false;
        });
        }
      }
    }();
  }

  @override
  Widget build(BuildContext context) {
    final tracks = _response?.tracks ?? const <MusicTrackItem>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calm Music'),
        actions: [
          // Debug button to quickly test remote playback (useful to
          // determine whether playback works at all on this device).
          IconButton(
            tooltip: 'Debug play remote',
            icon: const Icon(Icons.bug_report),
            onPressed: _testRemotePlayback,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _loadTracks(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildHeader(),

            const SizedBox(height: 16),

            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_error != null)
              _ErrorState(message: _error!, onRetry: _loadTracks)
            else if (tracks.isEmpty)
              const _EmptyState(message: 'No music tracks found.')
            else ...[
              ...tracks.map(
                (track) => _MusicTrackTile(
                  track: track,
                  playingId: _playingTrackId,
                  isPlaying: _isPlaying && _playingTrackId == track.id.toString(),
                  onToggle: _toggleTrack,
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }

  /// ONLY "ALL" mood kept
  MusicTracksResponse _demoTracksResponse() {
    final demo = [
      MusicTrackItem(
        id: 1001,
        title: 'Flute Meditation',
        description: 'Soothing Himalayan flute music',
        durationSeconds: 330,
        durationFormatted: '19:18',
        audioUrl: 'assets/images/music/flute.mp3.mp3',
        mood: 'All',
        thumbnail: '',
      ),
      MusicTrackItem(
        id: 1002,
        title: 'Forest Sounds',
        description: 'Forest ambient sounds',
        durationSeconds: 290,
        durationFormatted: '08:37',
        audioUrl: 'assets/images/music/forest.mp3.mp3',
        mood: 'All',
        thumbnail: '',
      ),
      MusicTrackItem(
        id: 1003,
        title: 'Om Chanting',
        description: 'Deep Om chanting ambiance',
        durationSeconds: 360,
        durationFormatted: '30:54',
        audioUrl: 'assets/images/music/om.mp3.mp3',
        mood: 'All',
        thumbnail: '',
      ),
    ];

    return MusicTracksResponse(
      tracks: demo,
      moods: const ['All'], // âœ” only ALL
      count: demo.length,
    );
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Widget _buildHeader() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: const [
            Icon(Icons.music_note, size: 40),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Relax instantly with calm and ambient music.',
                style: TextStyle(fontSize: 16),
              ),
            )
          ],
        ),
      ),
    );
  }
}

class _MusicTrackTile extends StatelessWidget {
  const _MusicTrackTile({
    required this.track,
    required this.playingId,
    required this.isPlaying,
    required this.onToggle,
  });

  final MusicTrackItem track;
  final String? playingId;
  final bool isPlaying;
  final void Function(MusicTrackItem) onToggle;

  @override
  Widget build(BuildContext context) {

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(isPlaying ? Icons.equalizer : Icons.library_music),
        title: Text(track.title),
        subtitle: Text(track.durationFormatted),
        trailing: IconButton(
          icon: Icon(
            isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
            size: 32,
          ),
          onPressed: () => onToggle(track),
        ),
        onTap: () => onToggle(track),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Icon(Icons.error, size: 40, color: Colors.red),
        const SizedBox(height: 10),
        Text(message, textAlign: TextAlign.center),
        TextButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Retry'),
        )
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Icon(Icons.music_off, size: 40, color: Colors.grey),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
      ],
    );
  }
}