import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:open_filex/open_filex.dart';
import '../models/playlist.dart';
import '../models/show.dart';
import '../services/api_service.dart';
import '../services/web_scraper_service.dart';
import '../core/constants.dart';

class AppStateProvider extends ChangeNotifier {
  List<Show> _shows = [];
  bool _isLoading = true;
  bool _hasError = false;

  List<Show> get shows => _shows;
  bool get isLoading => _isLoading;
  bool get hasError => _hasError;

  bool get updateAvailable => _updateAvailable;
  bool _updateAvailable = false;
  
  bool _isDownloading = false;
  bool get isDownloading => _isDownloading;
  double _downloadProgress = 0;
  double get downloadProgress => _downloadProgress;

  String? _newApkId;

  Future<void> initializeApp() async {
    _isLoading = true;
    _hasError = false;
    _shows = [];
    notifyListeners();

    try {
      // 0. Check for Updates
      debugPrint('Checking for updates...');
      await _checkForUpdates();
// ...

      // 1. Fetch from Google Drive
      debugPrint('Fetching from Google Drive...');
      final drivePlaylists = await ApiService.fetchPlaylists();
      debugPrint('Drive Playlists found: ${drivePlaylists.length}');
      
      // 2. Fetch from Doraemon Web Source
      debugPrint('Fetching from Web Source...');
      final webPlaylists = await WebScraperService.fetchDoraemonFromWeb(AppConstants.doraemonWebUrl);
      debugPrint('Web Playlists found: ${webPlaylists.length}');
      
      // Group them into shows
      _groupPlaylistsIntoShows(drivePlaylists, webPlaylists);
      debugPrint('Total shows: ${_shows.length}');
      
      if (_shows.isEmpty) {
        debugPrint('No shows found in any source.');
        _hasError = true;
      }
    } catch (e, stack) {
      _hasError = true;
      debugPrint('Error initializing app: $e');
      debugPrint('Stack trace: $stack');
    }

    _isLoading = false;
    notifyListeners();
  }

  void _groupPlaylistsIntoShows(List<Playlist> drive, List<Playlist> web) {
    Map<String, List<Playlist>> groups = {};

    // Group Drive playlists
    for (var p in drive) {
      if (p.name.toLowerCase().contains('doraemon')) {
        groups.putIfAbsent('Doraemon', () => []).add(p);
      } else {
        groups.putIfAbsent(p.name, () => []).add(p);
      }
    }

    // Group Web playlists
    for (var p in web) {
      groups.putIfAbsent('Doraemon', () => []).add(p);
    }

    _shows = groups.entries.map((e) {
      return Show(
        name: e.key,
        thumbnail: e.value.first.thumbnail,
        seasons: e.value,
      );
    }).toList();
  }

  Future<void> _checkForUpdates() async {
    try {
      // Look for 'version.json' in the specific Version folder
      final query = "'${AppConstants.versionFolderId}' in parents and name = 'version.json' and trashed = false";
      final url = 'https://www.googleapis.com/drive/v3/files?q=${Uri.encodeComponent(query)}&key=${AppConstants.googleDriveApiKey}&fields=files(id,name)';
      final response = await ApiService.client.get(Uri.parse(url));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final files = data['files'] as List;
        if (files.isNotEmpty) {
          final fileId = files[0]['id'];
          final contentUrl = 'https://www.googleapis.com/drive/v3/files/$fileId?alt=media&key=${AppConstants.googleDriveApiKey}';
          final contentResponse = await ApiService.client.get(Uri.parse(contentUrl));
          if (contentResponse.statusCode == 200) {
            final config = json.decode(contentResponse.body);
            final latestVersion = config['versionCode'] as int;
            
            debugPrint('Latest Version on Drive: $latestVersion');
            const currentVersion = 6; // Incremented for version 2.5
            debugPrint('Current App Version: $currentVersion');
            
            if (latestVersion > currentVersion) {
              _updateAvailable = true;
              _newApkId = config['apkId']; // Get the file ID of the APK from json
              debugPrint('UPDATE FOUND! APK ID: $_newApkId');
            } else {
              debugPrint('App is up to date.');
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Update check failed: $e');
    }
  }

  Future<void> applyUpdate(BuildContext context) async {
    if (_newApkId == null) return;

    if (Platform.isAndroid) {
      var status = await Permission.requestInstallPackages.request();
      if (!status.isGranted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Install permission is required to update.')),
        );
        return;
      }
    }

    _isDownloading = true;
    _downloadProgress = 0;
    notifyListeners();

    try {
      final directory = await getExternalStorageDirectory();
      final filePath = "${directory!.path}/update.apk";
      
      final downloadUrl = 'https://www.googleapis.com/drive/v3/files/$_newApkId?alt=media&key=${AppConstants.googleDriveApiKey}';
      
      final dio = Dio();
      await dio.download(
        downloadUrl,
        filePath,
        onReceiveProgress: (received, total) {
          if (total != -1) {
            _downloadProgress = received / total;
            notifyListeners();
          }
        },
      );

      _isDownloading = false;
      notifyListeners();

      // Trigger Installation
      if (Platform.isAndroid) {
        await OpenFilex.open(filePath);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Download complete. Please install the APK manually on this platform.')),
        );
      }
    } catch (e) {
      _isDownloading = false;
      notifyListeners();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Update failed: $e')),
      );
    }
  }
}
