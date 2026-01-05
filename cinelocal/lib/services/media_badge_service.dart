import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class MediaBadgesData {
  final String? resolution;
  final String? dynamicRange;
  final String? videoCodec;
  final List<String> audioBadges;
  final String? languageChip;

  MediaBadgesData({
    this.resolution,
    this.dynamicRange,
    this.videoCodec,
    this.audioBadges = const [],
    this.languageChip,
  });

  bool get hasData =>
      resolution != null ||
      dynamicRange != null ||
      videoCodec != null ||
      audioBadges.isNotEmpty ||
      languageChip != null;
}

class MediaBadgeService {
  final Map<String, MediaBadgesData> _cache = {};
  String? _cachedFfprobePath;

  /// Returns null if ffprobe is missing or fails significantly.
  Future<MediaBadgesData?> getBadges(String filePath) async {
    if (_cache.containsKey(filePath)) {
      return _cache[filePath];
    }

    try {
      final data = await _probeFile(filePath);
      if (data == null) return null;

      final badges = _mapToBadges(data);
      _cache[filePath] = badges;
      return badges;
    } catch (e) {
      debugPrint('[MediaBadgeService] Error probing $filePath: $e');
      return null;
    }
  }

  /// Ensures ffprobe is extracted to a valid location and returns the path.
  Future<String?> _ensureFfprobeExtracted() async {
    if (_cachedFfprobePath != null) return _cachedFfprobePath;

    try {
      final appDir = await getApplicationSupportDirectory();
      final binDir = Directory(p.join(appDir.path, 'bin'));
      if (!binDir.existsSync()) {
        await binDir.create(recursive: true);
      }

      final ffprobePath = p.join(binDir.path, 'ffprobe.exe');
      final ffprobeFile = File(ffprobePath);

      if (!ffprobeFile.existsSync()) {
        debugPrint('[MediaBadgeService] Extracting ffprobe to $ffprobePath...');
        final data = await rootBundle.load('bin/ffprobe.exe');
        final bytes = data.buffer.asUint8List();
        await ffprobeFile.writeAsBytes(bytes);
        debugPrint('[MediaBadgeService] Extraction complete.');
      }

      _cachedFfprobePath = ffprobePath;
      return ffprobePath;
    } catch (e) {
      debugPrint('[MediaBadgeService] Failed to extract ffprobe: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> _probeFile(String filePath) async {
    final ffprobePath = await _ensureFfprobeExtracted();
    if (ffprobePath == null) {
      debugPrint('[MediaBadgeService] Skip probe: ffprobe not available');
      return null;
    }

    try {
      final result = await Process.run(ffprobePath, [
        '-v',
        'quiet',
        '-print_format',
        'json',
        '-show_streams',
        filePath,
      ]);

      if (result.exitCode != 0) {
        debugPrint(
          '[MediaBadgeService] ffprobe exited with code ${result.exitCode}',
        );
        return null;
      }

      final jsonString = result.stdout as String;
      if (jsonString.trim().isEmpty) return null;

      return jsonDecode(jsonString) as Map<String, dynamic>;
    } on ProcessException catch (_) {
      return null;
    } catch (e) {
      debugPrint('[MediaBadgeService] Unexpected error: $e');
      return null;
    }
  }

  MediaBadgesData _mapToBadges(Map<String, dynamic> data) {
    String? resolution;
    String? dynamicRange;
    String? videoCodec;
    final List<String> audioBadges = [];
    final Set<String> uniqueLanguages = {};

    final streams = data['streams'] as List<dynamic>? ?? [];

    // 1. Parse Video (Primary Stream)
    final videoStream = streams.firstWhere(
      (s) => s['codec_type'] == 'video',
      orElse: () => null,
    );

    if (videoStream != null) {
      // Resolution
      final w = videoStream['width'] as int?;
      final h = videoStream['height'] as int?;
      if (w != null && h != null) {
        if (w >= 3800 || h >= 2100) {
          resolution = '4K';
        } else if (w >= 1900 || h >= 1000) {
          resolution = '1080p';
        } else if (w >= 1200 || h >= 700) {
          resolution = '720p';
        }
      }

      // Dynamic Range
      final tags = videoStream['tags'] as Map<String, dynamic>?;
      final colorTransfer = videoStream['color_transfer'] as String?;
      bool isDolby = false;
      if (tags != null) {
        if (tags.keys.any(
          (k) =>
              k.toLowerCase().contains('dovi') ||
              k.toLowerCase() == 'dv_profile',
        )) {
          isDolby = true;
        }
      }

      if (isDolby) {
        dynamicRange = 'DOLBY VISION';
      } else if (colorTransfer == 'smpte2084' ||
          colorTransfer == 'arib-std-b67') {
        dynamicRange = 'HDR';
      } else {
        dynamicRange = 'SDR';
      }

      // Video Codec
      final vCodec = videoStream['codec_name'] as String?;
      if (vCodec != null) {
        final lower = vCodec.toLowerCase();
        if (lower.contains('hevc') || lower.contains('h265')) {
          videoCodec = 'HEVC';
        } else if (lower.contains('av1')) {
          videoCodec = 'AV1';
        } else if (lower.contains('h264') || lower.contains('avc')) {
          videoCodec = 'H.264';
        }
      }
    }

    // 2. Parse Audio Streams (All Streams)
    final audioStreams = streams.where((s) => s['codec_type'] == 'audio');

    // Normalize language map
    final langMap = {
      'eng': 'EN',
      'hin': 'HI',
      'tel': 'TE',
      'tam': 'TA',
      'kan': 'KN',
      'mal': 'ML',
    };

    for (final audioStream in audioStreams) {
      final tags = audioStream['tags'] as Map<String, dynamic>?;

      // -- Language Processing --
      final rawLang = tags?['language'] as String?;
      if (rawLang != null && rawLang.isNotEmpty) {
        final lowerLang = rawLang.toLowerCase();
        String normalized = langMap[lowerLang] ?? lowerLang.toUpperCase();

        // Only add if it looks like a valid short code (2-3 chars), ignore weird strings if any
        if (normalized.length <= 3) {
          uniqueLanguages.add(normalized);
        }
      }

      // -- Audio Badge Processing --
      String? badge;

      final codec = audioStream['codec_name'] as String? ?? '';
      final profile = audioStream['profile'] as String? ?? '';

      // Determine base codec/label
      final lowerCodec = codec.toLowerCase();
      final lowerProfile = profile.toLowerCase();

      // Check Channels
      final channels = audioStream['channels'] as int?;
      final layout = audioStream['channel_layout'] as String?;
      String? channelStr;
      if (channels != null) {
        if (channels >= 8)
          channelStr = '7.1';
        else if (channels >= 6)
          channelStr = '5.1';
        else if (channels == 2)
          channelStr = '2.0';
      }
      // Layout override
      if (layout != null) {
        if (layout.contains('5.1')) channelStr = '5.1';
        if (layout.contains('7.1')) channelStr = '7.1';
      }

      // Identify Type
      String? type;
      bool isObjectBased = false;

      // Atmos check (often in tags)
      final title = tags?['title'] as String? ?? '';

      if (lowerProfile.contains('dts:x') ||
          title.toLowerCase().contains('dts:x')) {
        type = 'DTS:X';
        isObjectBased = true;
      } else if (title.toLowerCase().contains('atmos') ||
          lowerProfile.contains('atmos')) {
        type = 'Dolby Atmos';
        isObjectBased = true;
      } else if (lowerCodec.contains('dts')) {
        if (lowerProfile.contains('ma') ||
            lowerProfile.contains('high resolution')) {
          type = 'DTS-HD';
        } else {
          type = 'DTS';
        }
      } else if (lowerCodec.contains('truehd') ||
          lowerCodec.contains('ac3') ||
          lowerCodec.contains('eac3')) {
        type = 'Dolby';
      } else if (lowerCodec.contains('aac')) {
        type = 'AAC';
      }

      if (type != null) {
        if (isObjectBased) {
          badge = type;
        } else {
          // Channel based
          if (channelStr != null) {
            badge = '$type $channelStr';
          } else {
            badge = type;
          }
        }

        if (!audioBadges.contains(badge)) {
          audioBadges.add(badge!);
        }
      }
    }

    // Sort audio badges according to priority
    final priority = {
      'Dolby Atmos': 0,
      'DTS:X': 1,
      'DTS-HD': 2,
      'DTS': 3,
      'Dolby': 4,
      'AAC': 5,
    };

    int getScore(String b) {
      for (final key in priority.keys) {
        if (b.startsWith(key)) return priority[key]!;
      }
      return 99;
    }

    audioBadges.sort((a, b) => getScore(a).compareTo(getScore(b)));

    // Create Language Chip String
    String? languageChip;
    if (uniqueLanguages.isNotEmpty) {
      languageChip = uniqueLanguages.join(' / ');
    }

    return MediaBadgesData(
      resolution: resolution,
      dynamicRange: dynamicRange,
      videoCodec: videoCodec,
      audioBadges: audioBadges,
      languageChip: languageChip,
    );
  }
}
