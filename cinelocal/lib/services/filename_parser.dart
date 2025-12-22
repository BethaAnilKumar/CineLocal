import '../models/media_item.dart';

class ParsedInfo {
  final String title;
  final int? year;
  final int? season;
  final int? episode;
  final MediaType type;

  ParsedInfo({
    required this.title,
    this.year,
    this.season,
    this.episode,
    required this.type,
  });

  @override
  String toString() {
    return 'ParsedInfo(title: $title, year: $year, season: $season, episode: $episode, type: $type)';
  }
}

class FilenameParser {
  // Common junk tokens to ignore if they leak into the title or to clean up
  static const Set<String> _junk = {
    '1080p',
    '2160p',
    '720p',
    '480p',
    'x264',
    'x265',
    'hevc',
    'h264',
    'h265',
    'bluray',
    'web-dl',
    'webrip',
    'hdtv',
    'dvdrip',
    'hdr',
    'hdr10',
    'dv',
    'aac',
    'dts',
    'ac3',
    'eac3',
    'atmos',
    'remux',
    'proper',
    'repack',
  };

  static ParsedInfo parse(String filename) {
    // 1. Extension removal
    final nameWithoutExt = filename.contains('.')
        ? filename.substring(0, filename.lastIndexOf('.'))
        : filename;

    // 2. TV Show Detection (SxxExx or 1x01)
    // Regex for S01E01, S01.E01
    final sxeRegex = RegExp(
      r'(?:\b|[._\-])[sS](\d{1,2})[._\-]?[eE](\d{1,2})(?:\b|[._\-])',
      caseSensitive: false,
    );
    var sxeMatch = sxeRegex.firstMatch(nameWithoutExt);

    // Fallback for 1x01
    if (sxeMatch == null) {
      final xRegex = RegExp(
        r'(?:\b|[._\-])(\d{1,2})[xX](\d{1,2})(?:\b|[._\-])',
      );
      sxeMatch = xRegex.firstMatch(nameWithoutExt);
    }

    if (sxeMatch != null) {
      final season = int.parse(sxeMatch.group(1)!);
      final episode = int.parse(sxeMatch.group(2)!);

      // Title is everything before the match
      String rawTitle = nameWithoutExt.substring(0, sxeMatch.start);
      rawTitle = _cleanTitle(rawTitle);

      // Try to find year in title if present (e.g. "Show.Name.2020.S01E01")
      // But be careful, if year is part of the show name ok, but if it's separate token
      int? year = _findYear(rawTitle);
      if (year != null) {
        // If year is at the end of title, clean it?
        // Example: "The.Flash.2014" -> Title: "The Flash", Year: 2014
        // check if year string is in rawTitle
        final yearStr = year.toString();
        if (rawTitle.endsWith(yearStr) || rawTitle.contains('$yearStr ')) {
          // Remove year from title for cleaner display?
          // Usually for TV shows, the year IS part of the key if there are multiple shows.
          // But for display we might want "The Flash".
          // Let's keep it in the title if it's ambiguous, but the regex _findYear extracts it.
          // For now, let's just strip it from title if we found it.
          rawTitle = rawTitle.replaceAll(year.toString(), '').trim();
        }
      }

      return ParsedInfo(
        title: _finalizeTitle(rawTitle),
        year: year,
        season: season,
        episode: episode,
        type: MediaType.episode,
      );
    }

    // 3. Movie Detection (No SxxExx)
    // Find year first (1900-2099)
    int? year = _findYear(nameWithoutExt);
    String rawTitle = nameWithoutExt;

    if (year != null) {
      final yearIndex = nameWithoutExt.indexOf(year.toString());
      if (yearIndex > 0) {
        rawTitle = nameWithoutExt.substring(0, yearIndex);
      }
    }

    return ParsedInfo(
      title: _finalizeTitle(rawTitle),
      year: year,
      type: MediaType.movie,
    );
  }

  static String _cleanTitle(String raw) {
    // Replace dots, underscores, dashes with spaces
    String cleaned = raw.replaceAll(RegExp(r'[._\-]'), ' ');
    // Remove known garbage from end?
    // usually handled by cutting off at SxxExx or Year
    return cleaned;
  }

  static String _finalizeTitle(String raw) {
    String cleaned = _cleanTitle(raw);

    // Remove extra spaces
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();

    // Remove any trailing junk if it survived
    // e.g. "Ashok 1080p" if year wasn't found
    // Iterate words and remove if junk
    List<String> words = cleaned.split(' ');
    List<String> validWords = [];
    for (var w in words) {
      if (!_junk.contains(w.toLowerCase())) {
        validWords.add(w);
      }
    }

    return validWords.join(' ');
  }

  static int? _findYear(String input) {
    final yearRegex = RegExp(r'(?:\b|[._\-\(])((?:19|20)\d{2})(?:\b|[._\-\)])');
    // iterate matches, pick the last one that looks like a year?
    // Usually the one closest to the end of the "name" part is the year.
    // Or just the first one found?
    // "Ashok 2006" -> 2006
    final matches = yearRegex.allMatches(input);
    if (matches.isNotEmpty) {
      // Pick the first one if multiple?
      // "2001.Space.Odyssey.1968" -> Year 1968 is the release year, 2001 is part of title.
      // This is tricky.
      // Heuristic: If we have multiple years, usually the release year is the LAST one before SxxExx or Metadata.
      // But we passed in "input" which might be truncated already.

      // Let's take the first match as a candidate, but if there are multiple...
      // E.g. "Blade Runner 2049 2017" -> 2017 is the year.
      // So verify matches.

      int? bestYear;
      for (var m in matches) {
        bestYear = int.parse(m.group(1)!);
      }
      return bestYear; // Returns the last found year in the string
    }
    return null;
  }
}
