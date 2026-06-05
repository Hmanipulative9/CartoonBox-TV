import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';

class StorageService {
  static Future<void> saveLastVersion(int version) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(AppConstants.lastVersionKey, version);
  }

  static Future<int> getLastVersion() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(AppConstants.lastVersionKey) ?? 0;
  }

  // Save playback progress in seconds for a specific episode videoUrl
  static Future<void> saveProgress(String videoUrl, int seconds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('${AppConstants.historyKeyPrefix}$videoUrl', seconds);
  }

  // Get playback progress for an episode
  static Future<int> getProgress(String videoUrl) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('${AppConstants.historyKeyPrefix}$videoUrl') ?? 0;
  }
}
