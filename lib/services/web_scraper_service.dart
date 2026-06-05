import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as parser;
import 'package:html/dom.dart';
import '../models/playlist.dart';
import '../models/episode.dart';

class WebScraperService {
  static const List<String> _videoExtensions = ['.mp4', '.mkv', '.avi', '.mov', '.flv'];
  static const String _doraemonThumbnail = 'https://w0.peakpx.com/wallpaper/734/78/HD-wallpaper-doraemon-and-friends-with-background-of-planets-and-stars-doraemon.jpg';

  static Future<List<Playlist>> fetchDoraemonFromWeb(String baseUrl) async {
    final playlists = <Playlist>[];

    try {
      final response = await http.get(Uri.parse(baseUrl));
      if (response.statusCode == 200) {
        final document = parser.parse(response.body);
        final links = document.querySelectorAll('a');

        // This site looks like it has folders for Seasons
        for (var link in links) {
          final href = link.attributes['href'];
          final text = link.text.trim();

          if (href != null && href.endsWith('/') && !href.startsWith('..')) {
            // Handle relative vs absolute hrefs
            String folderUrl;
            if (href.startsWith('/')) {
              // Extract domain from baseUrl
              final uri = Uri.parse(baseUrl);
              folderUrl = '${uri.scheme}://${uri.host}${uri.port != 80 ? ":${uri.port}" : ""}$href';
            } else {
              folderUrl = baseUrl.endsWith('/') ? baseUrl + href : '$baseUrl/$href';
            }

            final folderName = text.replaceAll('/', '').trim();
            
            // Fetch episodes inside this "Season" folder
            final episodes = await _fetchEpisodesFromFolder(folderUrl);
            if (episodes.isNotEmpty) {
              playlists.add(Playlist(
                name: folderName, // e.g. "Season 1"
                thumbnail: _doraemonThumbnail,
                episodes: episodes,
              ));
            }
          }
        }
      }
    } catch (e) {
      print('Web Scraper Error: $e');
    }
    return playlists;
  }

  static Future<List<Episode>> _fetchEpisodesFromFolder(String folderUrl) async {
    final episodes = <Episode>[];
    try {
      final response = await http.get(Uri.parse(folderUrl));
      if (response.statusCode == 200) {
        final document = parser.parse(response.body);
        final links = document.querySelectorAll('a');

        for (var link in links) {
          final href = link.attributes['href'];
          final text = link.text.trim();

          if (href != null && _isVideoFile(href)) {
            String videoUrl;
            // Clean/fix common URI encoding issues in hrefs from the site
            final encodedHref = href.replaceAll(' ', '%20');
            
            if (encodedHref.startsWith('/')) {
              final uri = Uri.parse(folderUrl);
              videoUrl = '${uri.scheme}://${uri.host}${uri.port != 80 ? ":${uri.port}" : ""}$encodedHref';
            } else {
              videoUrl = folderUrl.endsWith('/') ? folderUrl + encodedHref : '$folderUrl/$encodedHref';
            }

            episodes.add(Episode(
              id: href,
              title: _cleanTitle(href),
              thumbnail: _doraemonThumbnail,
              videoUrl: videoUrl,
            ));
          }
        }
      }
    } catch (e) {
      print('Web Scraper Episode Error: $e');
    }
    return episodes;
  }

  static bool _isVideoFile(String href) {
    href = href.toLowerCase();
    return _videoExtensions.any((ext) => href.endsWith(ext));
  }

  static String _cleanTitle(String text) {
    String clean = Uri.decodeComponent(text);
    
    // Remove extensions
    for (var ext in _videoExtensions) {
      final regExp = RegExp(ext, caseSensitive: false);
      clean = clean.replaceAll(regExp, '');
    }

    // Remove common technical junk from the site
    final junkPatterns = [
      'Hindi Dubbed',
      '576p',
      'DVDRip',
      'x265',
      'HEVC',
      '10bit',
      'Random69',
      'HDTV',
      '720p',
      '1080p',
      'WEB DL',
      'Dual Audio',
      '[' , ']', '(', ')',
    ];

    for (var junk in junkPatterns) {
      clean = clean.replaceAll(junk, '');
    }

    // Replace multiple spaces and underscores
    clean = clean.replaceAll('_', ' ').replaceAll('-', ' ');
    clean = clean.replaceAll(RegExp(r'\s+'), ' ').trim();
    
    return clean;
  }
}
