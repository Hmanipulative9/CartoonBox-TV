import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../models/playlist.dart';
import '../../models/episode.dart';
import '../../services/storage_service.dart';
import '../widgets/player_controls.dart';

class PlayerScreen extends StatefulWidget {
  final Playlist playlist;
  final int initialIndex;

  const PlayerScreen({
    Key? key,
    required this.playlist,
    required this.initialIndex,
  }) : super(key: key);

  @override
  _PlayerScreenState createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late VideoPlayerController _controller;
  late int _currentIndex;
  bool _isInitialized = false;
  Timer? _progressTimer;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    _currentIndex = widget.initialIndex;
    
    // Force landscape mode for video player
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    _initPlayer();
  }

  Future<void> _initPlayer() async {
    setState(() {
      _isInitialized = false;
    });

    try {
      final episode = widget.playlist.episodes[_currentIndex];
      debugPrint('Initializing player for: ${episode.videoUrl}');
      _controller = VideoPlayerController.networkUrl(Uri.parse(episode.videoUrl));
      
      await _controller.initialize();
      await _controller.setVolume(1.0); // Explicitly set volume to max
      
      // Resume from saved progress
      final savedSeconds = await StorageService.getProgress(episode.videoUrl);
      bool shouldResume = false;
      
      if (savedSeconds > 0 && savedSeconds < _controller.value.duration.inSeconds - 10) {
        if (mounted) {
          final result = await _showResumeDialog(savedSeconds, episode.cleanTitle);
          shouldResume = result ?? true; // Default to resume if dismissed
        }
      }

      if (shouldResume) {
        await _controller.seekTo(Duration(seconds: savedSeconds));
      } else {
        await StorageService.saveProgress(episode.videoUrl, 0);
      }
      
      _controller.play();

      // Listen to auto-play next episode
      _controller.addListener(_checkVideoEnd);

      // Save progress periodically
      _progressTimer?.cancel();
      _progressTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
        if (_controller.value.isPlaying) {
          StorageService.saveProgress(
            episode.videoUrl,
            _controller.value.position.inSeconds,
          );
        }
      });

      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    } catch (e) {
      debugPrint('Video Player Error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error playing video: $e')),
        );
        // Go back if it fails
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) Navigator.pop(context);
        });
      }
    }
  }

  Future<bool?> _showResumeDialog(int savedSeconds, String episodeTitle) async {
    int minutes = savedSeconds ~/ 60;
    int seconds = savedSeconds % 60;
    final formattedTime = "$minutes:${seconds.toString().padLeft(2, '0')}";
    
    final FocusNode resumeFocus = FocusNode();
    final FocusNode startOverFocus = FocusNode();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      resumeFocus.requestFocus();
    });

    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Colors.white10, width: 1),
          ),
          title: Text(
            'Resume $episodeTitle?',
            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'You have already watched a portion of this episode.',
                style: TextStyle(color: Colors.white70, fontSize: 15),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                'Resumes at: $formattedTime',
                style: TextStyle(color: Theme.of(context).primaryColor, fontSize: 18, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actionsPadding: const EdgeInsets.only(bottom: 24, left: 16, right: 16),
          actionsAlignment: MainAxisAlignment.spaceEvenly,
          actions: <Widget>[
            Focus(
              focusNode: startOverFocus,
              child: Builder(
                builder: (context) {
                  final hasFocus = Focus.of(context).hasFocus;
                  return ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: hasFocus ? Colors.white : Colors.white10,
                      foregroundColor: hasFocus ? Colors.black : Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () {
                      Navigator.of(context).pop(false);
                    },
                    child: const Text('Start Over', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  );
                }
              ),
            ),
            Focus(
              focusNode: resumeFocus,
              child: Builder(
                builder: (context) {
                  final hasFocus = Focus.of(context).hasFocus;
                  return ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: hasFocus ? Theme.of(context).primaryColor : Theme.of(context).primaryColor.withOpacity(0.2),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color: hasFocus ? Colors.white : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(context).pop(true);
                    },
                    child: const Text('Resume', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  );
                }
              ),
            ),
          ],
        );
      },
    );
  }

  void _checkVideoEnd() {
    if (_controller.value.position == _controller.value.duration && _controller.value.duration > Duration.zero) {
      _controller.removeListener(_checkVideoEnd);
      _playNext();
    }
  }

  void _playNext() {
    if (_currentIndex < widget.playlist.episodes.length - 1) {
      // Clear progress of finished episode
      StorageService.saveProgress(widget.playlist.episodes[_currentIndex].videoUrl, 0);
      
      _controller.dispose();
      setState(() {
        _currentIndex++;
      });
      _initPlayer();
    } else {
      // Playlist finished
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    _controller.removeListener(_checkVideoEnd);
    _controller.dispose();
    WakelockPlus.disable();

    // Reset to portrait (or any orientation) when leaving player
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final episode = widget.playlist.episodes[_currentIndex];
    final hasNext = _currentIndex < widget.playlist.episodes.length - 1;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: _isInitialized
            ? Stack(
                fit: StackFit.expand,
                children: [
                  AspectRatio(
                    aspectRatio: _controller.value.aspectRatio,
                    child: VideoPlayer(_controller),
                  ),
                  PlayerControls(
                    controller: _controller,
                    title: episode.cleanTitle,
                    hasNext: hasNext,
                    onNext: _playNext,
                  ),
                ],
              )
            : const CircularProgressIndicator(color: Color(0xFFE50914)),
      ),
    );
  }
}
