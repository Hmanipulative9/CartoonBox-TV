import 'episode.dart';

class Playlist {
  final String name;
  final String thumbnail;
  final List<Episode> episodes;

  Playlist({
    required this.name,
    required this.thumbnail,
    required this.episodes,
  });

  factory Playlist.fromJson(Map<String, dynamic> json) {
    var list = json['episodes'] as List? ?? [];
    List<Episode> episodeList = list.map((i) => Episode.fromJson(i)).toList();

    return Playlist(
      name: json['name'] ?? '',
      thumbnail: json['thumbnail'] ?? '',
      episodes: episodeList,
    );
  }
}
