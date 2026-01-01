import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';



// This would be replaced with actual_audio_player or similar package
// For now, we use a mock implementation

class MeditationPage extends StatefulWidget {
  const MeditationPage({super.key});

  @override
  State<MeditationPage> createState() => _MeditationPageState();
}



class _MeditationPageState extends State<MeditationPage> {
  late AudioPlayer _audioPlayer;
  String? _loadedPath;
  
  final List<_MeditationCategory> _categories = const [
    // Using remote demo tracks (SoundHelix) so we don't rely on local assets
    _MeditationCategory(
      name: 'Relaxation',
      description: '',
      icon: Icons.spa,
      musicTitle: 'Calm Waters',
      musicDuration: '15:32',
      musicPath: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
    ),
    _MeditationCategory(
      name: 'Sleep',
      description: '',
      icon: Icons.nights_stay,
      musicTitle: 'Peaceful Dreams',
      musicDuration: '45:00',
      musicPath: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3',
    ),
    _MeditationCategory(
      name: 'Focus',
      description: '',
      icon: Icons.center_focus_strong,
      musicTitle: 'Clear Mind',
      musicDuration: '30:15',
      musicPath: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-3.mp3',
    ),
    _MeditationCategory(
      name: 'Gratitude',
      description: '',
      icon: Icons.favorite,
      musicTitle: 'Grateful Heart',
      musicDuration: '20:45',
      musicPath: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-4.mp3',
    ),
  ];

  bool _isPlaying = false;
  _MeditationCategory? _currentPlayingCategory;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();
    _audioPlayer.positionStream.listen((position) {
      setState(() {
        _currentPosition = position;
      });
    });
    _audioPlayer.durationStream.listen((duration) {
      setState(() {
        _totalDuration = duration ?? Duration.zero;
      });
    });
    _audioPlayer.playerStateStream.listen((playerState) {
      setState(() {
        _isPlaying = playerState.playing;
        // Keep the current playing category even when paused so the bottom sheet
        // can still show which track is loaded. Clear only when playback completed.
        if (playerState.processingState == ProcessingState.completed) {
          _currentPlayingCategory = null;
        }
      });
    });
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Color(0xFF7E57C2),
        elevation: 0,
        title: const Text('Meditation',
        style: TextStyle(
            color: Color.fromARGB(255, 248, 247, 247),
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            // Start from the top-left (the lighter/teal color)
            begin: Alignment.topLeft,
            // End at the bottom-right (the darker/navy color)
            end: Alignment.bottomRight,
            // Define the colors for the gradient
            colors: [
              // Deep navy/indigo-like color
              // Color(0xFF000814),
              // Dark teal/forest green color
              // Color(0xFF003D45),
              // Color(0xFF0B1C2D), // calm midnight blue
              // Color(0xFF1E3B3A),
              Color(0xFF102A2E), // deep calm teal
              Color(0xFF2F5D58),
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SoftFade(
                  child: Text(
                    'AI-Powered Calm',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Experience personalized meditation with AI-generated voice and ambient sounds crafted to help you relax wherever you are.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 16,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  'Select a Meditation',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: _categories.asMap().entries.map((entry) {
                    final index = entry.key;
                    final category = entry.value;

                    return SoftFade(
                      delay: index * 120,
                      child: _MeditationCategoryCard(
                        category: category,
                        onTap: () => _showSessionSheet(context, category),
                      ),
                    );
                  }).toList(),
                ),

                // const SizedBox(height: 36),
                // const Text(
                // 	 'Meditation Classes (Paid Sessions)',
                // 	 style: TextStyle(
                // 	 	 color: Colors.white,
                // 	 	 fontSize: 22,
                // 	 	 fontWeight: FontWeight.w600,
                // 	 ),
                // ),
                // const SizedBox(height: 4),
                // Text(
                // 	 'Join Meditation Classes',
                // 	 style: TextStyle(
                // 	 	 color: Colors.white.withOpacity(0.85),
                // 	 	 fontSize: 16,
                // 	 	 fontWeight: FontWeight.w500,
                // 	 ),
                // ),
                // const SizedBox(height: 8),
                // Text(
                // 	 'Schedule meditation sessions with certified trainers. Choose from flexible plans and pay per session.',
                // 	 style: TextStyle(
                // 	 	 color: Colors.white.withOpacity(0.85),
                // 	 	 fontSize: 15,
                // 	 	 height: 1.4,
                // 	 ),
                // ),
                const SizedBox(height: 20),
                _ClassesSection(onBook: _onBookClass),
                const SizedBox(height: 32),
                SoftFade(
                  delay: 600,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text(
                    '“Take a deep breath. Calmness begins the moment you decide to pause.”',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSessionSheet(BuildContext context, _MeditationCategory category) async {
    // Preload the audio to get the duration immediately
    if (_loadedPath != category.musicPath) {
      try {
        if (category.musicPath.startsWith('http')) {
          await _audioPlayer.setUrl(category.musicPath);
        } else {
          await _audioPlayer.setAsset(category.musicPath);
        }
        _loadedPath = category.musicPath;
      } catch (e) {
        // If loading fails, the fallback duration will be shown
        debugPrint('Error preloading audio: $e');
      }
    }
    
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    category.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                category.description,
                style: const TextStyle(fontSize: 16, height: 1.4),
              ),
              const SizedBox(height: 24),
              // Music Player Section
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  // Use the Dark Forest Green for a lighter accent background on white sheet
                  color: const Color(0xFF2A5242).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFF2A5242).withOpacity(0.3),
                  ),
                ),
                child: Column(
                  children: [
                    // Music Title
                    Text(
                      category.musicTitle,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Duration from audio player (actual playtime)
                    StreamBuilder<Duration?>(
                      stream: _audioPlayer.durationStream,
                      builder: (context, durSnap) {
                        final total = durSnap.data ?? Duration.zero;
                        final isThisTrack = _loadedPath == category.musicPath;
                        // Show actual duration if loaded and available, otherwise show fallback
                        if (total.inMilliseconds > 0 && isThisTrack) {
                          return Text(
                            'Duration: ${_formatDuration(total)}',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                            ),
                          );
                        } else {
                          return Text(
                            'Duration: ${category.musicDuration}',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                            ),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    // Progress Bar (driven by audio player's streams so the sheet updates in real-time)
                    Column(
                      children: [
                        StreamBuilder<Duration>(
                          stream: _audioPlayer.positionStream,
                          builder: (context, posSnap) {
                            final position = posSnap.data ?? Duration.zero;
                            return StreamBuilder<Duration?>(
                              stream: _audioPlayer.durationStream,
                              builder: (context, durSnap) {
                                final total = durSnap.data ?? Duration.zero;
                                final max = total.inMilliseconds > 0 ? total.inMilliseconds.toDouble() : 1.0;
                                final value = max > 0 ? position.inMilliseconds.toDouble().clamp(0.0, max) : 0.0;
                                return Column(
                                  children: [
                                    SliderTheme(
                                      data: SliderThemeData(
                                        trackHeight: 4,
                                        thumbShape: const RoundSliderThumbShape(
                                          enabledThumbRadius: 8,
                                        ),
                                        overlayShape: const RoundSliderOverlayShape(
                                          overlayRadius: 14,
                                        ),
                                      ),
                                      child: Slider(
                                        value: value,
                                        max: max,
                                        onChanged: (v) {
                                          final seekTo = Duration(milliseconds: v.toInt());
                                          _audioPlayer.seek(seekTo);
                                        },
                                        // --- UPDATED SLIDER COLOR (Soft Gold) ---
                                        activeColor: const Color(0xFFA37D45), // Soft Gold
                                        inactiveColor: const Color(0xFFA37D45).withOpacity(0.3), // Soft Gold
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            _formatDuration(position),
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                          Text(
                                            _formatDuration(total),
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Control Buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
  // ⏮ PREVIOUS BUTTON
  Container(
    decoration: BoxDecoration(
      color: Colors.white,
      shape: BoxShape.circle,
      border: Border.all(
        color: const Color(0xFF2A5242).withOpacity(0.3),
      ),
    ),
    child: IconButton(
      onPressed: () async {
        // Previous logic (restart current track)
        await _audioPlayer.seek(Duration.zero);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Previous'),
            duration: Duration(seconds: 1),
          ),
        );
      },
      icon: const Icon(
        Icons.skip_previous_rounded,
        color: Color(0xFF2A5242),
        size: 28,
      ),
    ),
  ),

  const SizedBox(width: 24),

  // ▶ PLAY / PAUSE BUTTON
  Container(
    decoration: const BoxDecoration(
      color: Color(0xFFA37D45), // Soft Gold
      shape: BoxShape.circle,
    ),
    child: IconButton(
      onPressed: () async {
        try {
          if (_loadedPath != category.musicPath) {
            if (category.musicPath.startsWith('http')) {
              await _audioPlayer.setUrl(category.musicPath);
            } else {
              await _audioPlayer.setAsset(category.musicPath);
            }
            _loadedPath = category.musicPath;
          }

          if (_audioPlayer.playing) {
            await _audioPlayer.pause();
            setState(() => _currentPlayingCategory = null);
          } else {
            await _audioPlayer.play();
            setState(() => _currentPlayingCategory = category);
          }

          final statusText = _audioPlayer.playing
              ? 'Playing "${category.musicTitle}"...'
              : 'Paused "${category.musicTitle}"';

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(statusText),
              duration: const Duration(seconds: 1),
            ),
          );
        } catch (e) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Audio error: $e')),
          );
        }
      },
      icon: StreamBuilder<PlayerState>(
        stream: _audioPlayer.playerStateStream,
        builder: (context, snap) {
          final playing = snap.data?.playing ?? false;
          final isThisTrack = _loadedPath == category.musicPath;
          return Icon(
            isThisTrack && playing
                ? Icons.pause_rounded
                : Icons.play_arrow_rounded,
            color: Colors.white,
            size: 32,
          );
        },
      ),
    ),
  ),

  const SizedBox(width: 24),

  // ⏭ NEXT BUTTON
  Container(
    decoration: BoxDecoration(
      color: Colors.white,
      shape: BoxShape.circle,
      border: Border.all(
        color: const Color(0xFF2A5242).withOpacity(0.3),
      ),
    ),
    child: IconButton(
      onPressed: () async {
        final newPosition =
            _currentPosition + const Duration(seconds: 10);
        await _audioPlayer.seek(
          newPosition <= _totalDuration
              ? newPosition
              : _totalDuration,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Next'),
            duration: Duration(seconds: 1),
          ),
        );
      },
      icon: const Icon(
        Icons.skip_next_rounded,
        color: Color(0xFF2A5242),
        size: 28,
      ),
    ),
  ),
],

                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _startSession(sheetContext, category),
                  icon: const Icon(Icons.self_improvement),
                  label: const Text('Start Meditation Session'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    // --- UPDATED BUTTON BACKGROUND COLOR (Soft Gold) ---
                    backgroundColor: const Color(0xFFA37D45), // Soft Gold
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  void _startSession(BuildContext context, _MeditationCategory category) {
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Starting ${category.name} session with AI-generated ambient audio...',
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _onBookClass(String planName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Booking flow for $planName coming soon!'),
        duration: const Duration(seconds: 3),
      ),
    );
  }
}

class _MeditationCard extends StatelessWidget {
  const _MeditationCard({required this.session, required this.onTap});

  final MeditationSessionItem session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      color: Colors.white.withOpacity(0.18),
      child: ListTile(
        onTap: onTap,
        leading: Icon(
          Icons.self_improvement,
          color: Colors.white.withOpacity(0.9),
          size: 32,
        ),
        title: Text(
          session.title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          [
            session.category,
            '${session.durationMinutes} min',
            session.difficulty,
          ].join(' • '),
          style: TextStyle(color: Colors.white.withOpacity(0.85)),
        ),
        trailing: const Icon(
          Icons.chevron_right,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _FeaturedSessionCard extends StatelessWidget {
  const _FeaturedSessionCard({required this.session, required this.onTap});

  final MeditationSessionItem session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 220,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.18),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.2)),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              session.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const Spacer(),
            Text(
              '${session.durationMinutes} min • ${session.difficulty}',
              style: TextStyle(color: Colors.white.withOpacity(0.85)),
            ),
          ],
        ),
      ),
    );
  }
}

class _DifficultySelector extends StatelessWidget {
  const _DifficultySelector({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: options.map((option) {
          final isSelected = option == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(option),
              selected: isSelected,
              onSelected: (_) => onSelected(option),
            ),
          );
        }).toList(),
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
        Icon(Icons.error_outline, size: 48, color: Colors.red.shade400),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white),
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Retry'),
        ),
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
        const Icon(Icons.hourglass_empty, size: 48, color: Colors.white),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white),
        ),
      ],
    );
  }
}

class _ClassesSection extends StatelessWidget {
  const _ClassesSection({required this.onBook});

  final void Function(String planName) onBook;

  @override
  Widget build(BuildContext context) {
    final classOptions = [
      _ClassOption(
        title: 'One-Day Class',
        description: 'Join a single guided session for quick relaxation.',
        icon: Icons.event_available,
      ),
      _ClassOption(
        title: 'Regular Plan',
        description: 'Create weekly practice with live instructors.',
        icon: Icons.repeat,
      ),
      _ClassOption(
        title: 'Online Video Sessions',
        description: 'Attend virtual meditation classes at your convenience.',
        icon: Icons.videocam,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Meditation Classes (paid sessions)',
          style: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Schedule sessions with certified trainers. Previews below are placeholders.',
          style: TextStyle(color: Colors.white.withOpacity(0.85)),
        ),
        const SizedBox(height: 12),
        ...classOptions.map(
          (option) => Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.14),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.2)),
              ),
              child: ListTile(
                leading: Icon(option.icon, color: Colors.white, size: 32),
                title: Text(
                  option.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  option.description,
                  style: TextStyle(color: Colors.white.withOpacity(0.85)),
                ),
                trailing: ElevatedButton(
                  onPressed: () => onBook(option.title),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    // --- UPDATED BOOK BUTTON FONT COLOR (Dark Charcoal) ---
                    foregroundColor: const Color(0xFF0F1E2A), // Use darkest background color
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Book'),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ClassOption {
  const _ClassOption({
    required this.title,
    required this.description,
    required this.icon,
  });

  final String title;
  final String description;
  final IconData icon;
}

// -- Helper data types and cards used by this page --

class _MeditationCategory {
  const _MeditationCategory({
    required this.name,
    required this.description,
    required this.icon,
    required this.musicTitle,
    required this.musicDuration,
    required this.musicPath,
  });

  final String name;
  final String description;
  final IconData icon;
  final String musicTitle;
  final String musicDuration;
  final String musicPath;
}

class _MeditationCategoryCard extends StatelessWidget {
  const _MeditationCategoryCard({
    required this.category,
    required this.onTap,
  });

  final _MeditationCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 160,
        padding: const EdgeInsets.all(14),
        // decoration: BoxDecoration(
        //   color: Colors.white.withOpacity(0.08),
        //   borderRadius: BorderRadius.circular(14),
        //   border: Border.all(color: Colors.white.withOpacity(0.08)),
        // ),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.10),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: Colors.white.withOpacity(0.12),
          ),
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(category.icon, color: Colors.white, size: 28),
            ),
            const SizedBox(height: 12),
            Text(
              category.name,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              category.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

/// Simple local model used by preview cards in this screen.
// 💡 CORRECTED CODE
class MeditationSessionItem {
  final String title;
  final String subtitle;
  final String description;
  final String category;
  final int durationMinutes;
  final String difficulty;
  final String audioUrl;

  const MeditationSessionItem({
    required this.title,
    this.subtitle = '',
    this.description = '',
    required this.category,
    this.durationMinutes = 10,
    this.difficulty = 'Beginner',
    this.audioUrl = '',
  });
}
// 🌿 Soft fade + lift animation (calm & natural)
class SoftFade extends StatelessWidget {
  final Widget child;
  final int delay;
  const SoftFade({super.key, required this.child, this.delay = 0});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 900),
      tween: Tween(begin: 0, end: 1),
      curve: Curves.easeOutCubic,
      builder: (_, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}