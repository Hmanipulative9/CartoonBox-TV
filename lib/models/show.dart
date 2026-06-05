import 'playlist.dart';

class Show {
  final String name;
  final String thumbnail;
  final List<Playlist> seasons;

  Show({
    required this.name,
    required this.thumbnail,
    required this.seasons,
  });
}
