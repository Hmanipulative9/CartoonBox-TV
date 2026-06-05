import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/playlist.dart';
import '../../services/storage_service.dart';
import 'player_screen.dart';

class PlaylistScreen extends StatefulWidget {
  final Playlist playlist;

  const PlaylistScreen({Key? key, required this.playlist}) : super(key: key);

  @override
  _PlaylistScreenState createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  Map<String, int> _progressMap = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    for (var episode in widget.playlist.episodes) {
      int seconds = await StorageService.getProgress(episode.videoUrl);
      _progressMap[episode.videoUrl] = seconds;
    }
    setState(() {
      _isLoading = false;
    });
  }

  String _formatDuration(int totalSeconds) {
    if (totalSeconds == 0) return '';
    int minutes = totalSeconds ~/ 60;
    int seconds = totalSeconds % 60;
    return 'Resumes at $minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.playlist.name),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
            child: ListView.builder(
              itemCount: widget.playlist.episodes.length,
              itemBuilder: (context, index) {
                final episode = widget.playlist.episodes[index];
                final progressSeconds = _progressMap[episode.videoUrl] ?? 0;

                return EpisodeListItem(
                  title: episode.cleanTitle,
                  imageUrl: episode.thumbnail,
                  progressSeconds: progressSeconds,
                  formattedProgress: _formatDuration(progressSeconds),
                  onTap: () async {
                    // Navigate to Player and await return to refresh progress
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PlayerScreen(
                          playlist: widget.playlist,
                          initialIndex: index,
                        ),
                      ),
                    );
                    _loadProgress();
                  },
                );
              },
            ),
          ),
    );
  }
}

class EpisodeListItem extends StatefulWidget {
  final String title;
  final String imageUrl;
  final int progressSeconds;
  final String formattedProgress;
  final VoidCallback onTap;

  const EpisodeListItem({
    Key? key,
    required this.title,
    required this.imageUrl,
    required this.progressSeconds,
    required this.formattedProgress,
    required this.onTap,
  }) : super(key: key);

  @override
  State<EpisodeListItem> createState() => _EpisodeListItemState();
}

class _EpisodeListItemState extends State<EpisodeListItem> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (hasFocus) {
        setState(() {
          _isFocused = hasFocus;
        });
      },
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(12),
        focusColor: Colors.transparent,
        highlightColor: Colors.transparent,
        splashColor: Colors.transparent,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _isFocused ? Colors.white.withOpacity(0.08) : Colors.white.withOpacity(0.02),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _isFocused ? Theme.of(context).primaryColor : Colors.white.withOpacity(0.05),
              width: 2.5,
            ),
            boxShadow: _isFocused
                ? [
                    BoxShadow(
                      color: Theme.of(context).primaryColor.withOpacity(0.25),
                      blurRadius: 10,
                      spreadRadius: 1,
                    )
                  ]
                : [],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Play/Movie Icon indicator on focus
              Container(
                width: 40,
                alignment: Alignment.center,
                child: Icon(
                  _isFocused ? Icons.play_arrow : Icons.movie_outlined,
                  color: _isFocused ? Theme.of(context).primaryColor : Colors.white30,
                  size: 24,
                ),
              ),
              const SizedBox(width: 8),
              
              // Thumbnail
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 160,
                  height: 90, // 16:9 aspect ratio
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CachedNetworkImage(
                        imageUrl: widget.imageUrl,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          color: Colors.grey[900],
                          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: Colors.grey[900],
                          child: const Icon(Icons.movie, color: Colors.white24, size: 30),
                        ),
                      ),
                      if (widget.progressSeconds > 0)
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: Container(
                            height: 4,
                            color: Colors.white24,
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: 0.7, // Visual indication of watch status
                              child: Container(color: Theme.of(context).primaryColor),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 20),
              
              // Metadata on the right
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      widget.title,
                      style: TextStyle(
                        color: _isFocused ? Colors.white : Colors.white.withOpacity(0.85),
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (widget.progressSeconds > 0) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.history, 
                            color: _isFocused ? Colors.redAccent : Colors.white38, 
                            size: 14
                          ),
                          const SizedBox(width: 6),
                          Text(
                            widget.formattedProgress,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: _isFocused ? Colors.white70 : Colors.white38,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              
              // Watch label on focus
              if (_isFocused)
                Container(
                  margin: const EdgeInsets.only(right: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.play_arrow, color: Colors.white, size: 16),
                      SizedBox(width: 4),
                      Text(
                        'WATCH NOW',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
