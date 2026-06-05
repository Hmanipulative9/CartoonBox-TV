import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

class PlayerControls extends StatefulWidget {
  final VideoPlayerController controller;
  final String title;
  final VoidCallback onNext;
  final bool hasNext;

  const PlayerControls({
    Key? key,
    required this.controller,
    required this.title,
    required this.onNext,
    required this.hasNext,
  }) : super(key: key);

  @override
  _PlayerControlsState createState() => _PlayerControlsState();
}

class _PlayerControlsState extends State<PlayerControls> {
  bool _isVisible = true;
  Timer? _hideTimer;
  double _volume = 1.0;
  bool _showVolumeSlider = false;

  final FocusNode _playPauseNode = FocusNode();
  final FocusNode _rewindNode = FocusNode();
  final FocusNode _forwardNode = FocusNode();
  final FocusNode _nextBtnNode = FocusNode();
  final FocusNode _backBtnNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _startHideTimer();
    _volume = widget.controller.value.volume;
    // Request focus on Play button initially
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _playPauseNode.requestFocus();
    });
  }

  void _startHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 5), () {
      if (mounted && widget.controller.value.isPlaying) {
        setState(() => _isVisible = false);
      }
    });
  }

  void _showControls() {
    setState(() {
      _isVisible = true;
      _startHideTimer();
    });
    // Return focus to play button when showing controls if nothing is focused
    if (!_playPauseNode.hasFocus && !_rewindNode.hasFocus && !_forwardNode.hasFocus) {
       _playPauseNode.requestFocus();
    }
  }

  void _seek(int seconds) {
    final newPosition = widget.controller.value.position + Duration(seconds: seconds);
    widget.controller.seekTo(newPosition);
    _showControls();
  }

  void _togglePlayPause() {
    setState(() {
      if (widget.controller.value.isPlaying) {
        widget.controller.pause();
        _isVisible = true;
      } else {
        widget.controller.play();
        _startHideTimer();
      }
    });
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _playPauseNode.dispose();
    _rewindNode.dispose();
    _forwardNode.dispose();
    _nextBtnNode.dispose();
    _backBtnNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: <LogicalKeySet, Intent>{
        LogicalKeySet(LogicalKeyboardKey.select): const ActivateIntent(),
        LogicalKeySet(LogicalKeyboardKey.enter): const ActivateIntent(),
        LogicalKeySet(LogicalKeyboardKey.mediaPlayPause): const ActivateIntent(),
      },
      child: Focus(
        autofocus: true,
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent || event is KeyRepeatEvent) {
            _showControls();
            if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
              _seek(-10);
              return KeyEventResult.handled;
            } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
              _seek(10);
              return KeyEventResult.handled;
            } else if (event.logicalKey == LogicalKeyboardKey.mediaPlay || event.logicalKey == LogicalKeyboardKey.mediaPause) {
              if (event is KeyDownEvent) {
                _togglePlayPause();
              }
              return KeyEventResult.handled;
            }
          }
          return KeyEventResult.ignored;
        },
        child: GestureDetector(
          onTap: () {
            if (_isVisible) {
              setState(() => _isVisible = false);
            } else {
              _showControls();
            }
          },
          onDoubleTapDown: (details) {
            final screenWidth = MediaQuery.of(context).size.width;
            if (details.globalPosition.dx > screenWidth / 2) {
              _seek(10);
            } else {
              _seek(-10);
            }
          },
          child: Stack(
            children: [
              Container(color: Colors.transparent), // Catch all taps
              AnimatedOpacity(
                opacity: _isVisible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 300),
                child: IgnorePointer(
                  ignoring: !_isVisible,
                  child: Container(
                    color: Colors.black54,
                    child: Stack(
                      children: [
                        // Top Bar
                        Positioned(
                          top: 40,
                          left: 40,
                          right: 40,
                          child: Row(
                            children: [
                              IconButton(
                                focusNode: _backBtnNode,
                                icon: const Icon(Icons.arrow_back, color: Colors.white, size: 30),
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                child: Text(
                                  widget.title,
                                  style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Center Controls
                        Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _ControlButton(
                                icon: Icons.replay_10,
                                focusNode: _rewindNode,
                                onPressed: () => _seek(-10),
                              ),
                              const SizedBox(width: 50),
                              _ControlButton(
                                icon: widget.controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
                                isPrimary: true,
                                focusNode: _playPauseNode,
                                onPressed: _togglePlayPause,
                              ),
                              const SizedBox(width: 50),
                              _ControlButton(
                                icon: Icons.forward_10,
                                focusNode: _forwardNode,
                                onPressed: () => _seek(10),
                              ),
                              if (widget.hasNext) ...[
                                const SizedBox(width: 50),
                                _ControlButton(
                                  icon: Icons.skip_next,
                                  focusNode: _nextBtnNode,
                                  onPressed: widget.onNext,
                                ),
                              ],
                            ],
                          ),
                        ),

                        // Bottom Progress
                        Positioned(
                          bottom: 50,
                          left: 50,
                          right: 50,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(_formatDuration(widget.controller.value.position), style: const TextStyle(color: Colors.white, fontSize: 18)),
                                    Text(_formatDuration(widget.controller.value.duration), style: const TextStyle(color: Colors.white, fontSize: 18)),
                                  ],
                                ),
                              ),
                              VideoProgressIndicator(
                                widget.controller,
                                allowScrubbing: true,
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                colors: const VideoProgressColors(
                                  playedColor: Colors.red,
                                  bufferedColor: Colors.white24,
                                  backgroundColor: Colors.white12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return duration.inHours > 0 
        ? "${twoDigits(duration.inHours)}:$twoDigitMinutes:$twoDigitSeconds"
        : "$twoDigitMinutes:$twoDigitSeconds";
  }
}

class _ControlButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final bool isPrimary;
  final FocusNode focusNode;

  const _ControlButton({
    required this.icon,
    required this.onPressed,
    this.isPrimary = false,
    required this.focusNode,
  });

  @override
  State<_ControlButton> createState() => _ControlButtonState();
}

class _ControlButtonState extends State<_ControlButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      focusNode: widget.focusNode,
      onTap: widget.onPressed,
      onFocusChange: (hasFocus) => setState(() => _isHovered = hasFocus),
      borderRadius: BorderRadius.circular(50),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.all(widget.isPrimary ? 20 : 15),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.focusNode.hasFocus 
              ? Colors.red 
              : (widget.isPrimary ? Colors.white24 : Colors.transparent),
          boxShadow: widget.focusNode.hasFocus 
              ? [BoxShadow(color: Colors.red.withOpacity(0.5), blurRadius: 15, spreadRadius: 5)]
              : [],
        ),
        child: Icon(
          widget.icon,
          color: Colors.white,
          size: widget.isPrimary ? 60 : 40,
        ),
      ),
    );
  }
}
