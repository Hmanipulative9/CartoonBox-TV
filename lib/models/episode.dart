class Episode {
  final String id;
  final String title;
  final String thumbnail;
  final String videoUrl;

  Episode({
    required this.id,
    required this.title,
    required this.thumbnail,
    required this.videoUrl,
  });

  factory Episode.fromJson(Map<String, dynamic> json) {
    return Episode(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      thumbnail: json['thumbnail'] ?? '',
      videoUrl: json['videoUrl'] ?? '',
    );
  }

  String get cleanTitle {
    // 1. Remove file extensions if present
    String cleaned = title;
    if (cleaned.contains('.')) {
      cleaned = cleaned.substring(0, cleaned.lastIndexOf('.'));
    }
    
    // 2. Regex to search for patterns like S02E01, s2e1, S02 E01, S02-E01, etc.
    final sEPattern = RegExp(r'[sS]\d+\s*[-_]?\s*[eE]\d+');
    final sEMatch = sEPattern.firstMatch(cleaned);
    if (sEMatch != null) {
      return sEMatch.group(0)!.toUpperCase().replaceAll(RegExp(r'\s+|-|_'), '');
    }

    // 3. Regex to search for standalone Episode/EP/Ep/E followed by numbers
    final epPattern = RegExp(r'(?:[eE][pP]?|[eE]pisode|[eE]p)\s*[-_]?\s*(\d+)', caseSensitive: false);
    final epMatch = epPattern.firstMatch(cleaned);
    if (epMatch != null) {
      final epNum = epMatch.group(1);
      if (epNum != null) {
        return "EP${epNum.padLeft(2, '0')}";
      }
    }

    return cleaned.trim();
  }
}
