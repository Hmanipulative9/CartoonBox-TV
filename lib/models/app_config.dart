import 'playlist.dart';

class AppConfig {
  final int version;
  final List<Playlist> playlists;

  AppConfig({
    required this.version,
    required this.playlists,
  });

  factory AppConfig.fromJson(Map<String, dynamic> json) {
    var list = json['playlists'] as List? ?? [];
    List<Playlist> playlistList = list.map((i) => Playlist.fromJson(i)).toList();

    return AppConfig(
      version: json['version'] ?? 1,
      playlists: playlistList,
    );
  }
}
