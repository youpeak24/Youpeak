import 'package:flutter/material.dart';

/// Feed categories shown as filter chips under the search bar.
enum MediaCategory { all, music, trending, movies, gaming }

extension MediaCategoryX on MediaCategory {
  String get label => switch (this) {
        MediaCategory.all => 'All',
        MediaCategory.music => 'Music',
        MediaCategory.trending => 'Trending',
        MediaCategory.movies => 'Movies',
        MediaCategory.gaming => 'Gaming',
      };
}

/// A video / song shown in the feed, the player, Shorts and Music chart.
@immutable
class VideoItem {
  const VideoItem({
    required this.id,
    required this.title,
    required this.channel,
    required this.thumbnail,
    required this.avatar,
    required this.views,
    required this.duration,
    required this.age,
    required this.category,
    this.isShort = false,
  });

  final String id;
  final String title;
  final String channel;
  final String thumbnail;
  final String avatar;

  /// Pre-formatted, e.g. "1.9M".
  final String views;

  /// "m:ss" or "h:mm:ss".
  final String duration;

  /// Relative time, e.g. "2mo ago".
  final String age;
  final MediaCategory category;
  final bool isShort;

  String get url => 'https://youpeak.app/v/$id';

  String get subtitle => '$channel • $age';

  int get seconds {
    final parts = duration.split(':').map((e) => int.tryParse(e) ?? 0).toList();
    var total = 0;
    for (final p in parts) {
      total = total * 60 + p;
    }
    return total;
  }

  @override
  bool operator ==(Object other) => other is VideoItem && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

enum FormatKind { audio, video }

/// One selectable output in the download sheet.
@immutable
class DownloadFormat {
  const DownloadFormat({
    required this.id,
    required this.label,
    required this.container,
    required this.kind,
    required this.sizeMb,
    this.badge,
  });

  final String id;
  final String label;
  final String container;
  final FormatKind kind;
  final double sizeMb;
  final String? badge;

  String get sizeLabel => sizeMb >= 1024 ? '${(sizeMb / 1024).toStringAsFixed(2)} GB' : '${sizeMb.toStringAsFixed(sizeMb < 10 ? 1 : 0)} MB';

  /// Formats offered for [item], sized from its duration.
  static List<DownloadFormat> forItem(VideoItem item) {
    final s = item.seconds.clamp(10, 36000);
    double mb(double perSecond) => s * perSecond;
    return [
      DownloadFormat(id: 'mp3_128', label: 'MP3 · 128 kbps', container: 'mp3', kind: FormatKind.audio, sizeMb: mb(0.016)),
      DownloadFormat(id: 'mp3_320', label: 'MP3 · 320 kbps', container: 'mp3', kind: FormatKind.audio, sizeMb: mb(0.04), badge: 'High quality'),
      DownloadFormat(id: 'm4a', label: 'M4A · AAC', container: 'm4a', kind: FormatKind.audio, sizeMb: mb(0.03)),
      DownloadFormat(id: 'v360', label: '360p', container: 'mp4', kind: FormatKind.video, sizeMb: mb(0.09)),
      DownloadFormat(id: 'v720', label: '720p HD', container: 'mp4', kind: FormatKind.video, sizeMb: mb(0.22), badge: 'HD'),
      DownloadFormat(id: 'v1080', label: '1080p Full HD', container: 'mp4', kind: FormatKind.video, sizeMb: mb(0.40), badge: 'Full HD'),
    ];
  }
}

enum DownloadStatus { queued, downloading, paused, completed }

@immutable
class DownloadTask {
  const DownloadTask({
    required this.id,
    required this.item,
    required this.format,
    this.progress = 0,
    this.status = DownloadStatus.queued,
    this.inVault = false,
  });

  final String id;
  final VideoItem item;
  final DownloadFormat format;

  /// 0..1
  final double progress;
  final DownloadStatus status;
  final bool inVault;

  bool get isAudio => format.kind == FormatKind.audio;
  bool get isDone => status == DownloadStatus.completed;

  DownloadTask copyWith({double? progress, DownloadStatus? status, bool? inVault}) => DownloadTask(
        id: id,
        item: item,
        format: format,
        progress: progress ?? this.progress,
        status: status ?? this.status,
        inVault: inVault ?? this.inVault,
      );
}

enum SiteCategory { social, video, music, tools }

extension SiteCategoryX on SiteCategory {
  String get label => switch (this) {
        SiteCategory.social => 'Social',
        SiteCategory.video => 'Video',
        SiteCategory.music => 'Music',
        SiteCategory.tools => 'Tools',
      };
}

@immutable
class SiteEntry {
  const SiteEntry({required this.name, required this.url, required this.category, required this.color, this.icon});

  final String name;
  final String url;
  final SiteCategory category;

  /// Third-party site brand colour (not the Youpeak palette).
  final Color color;
  final IconData? icon;

  @override
  bool operator ==(Object other) => other is SiteEntry && other.url == url;

  @override
  int get hashCode => url.hashCode;
}

enum HubThemeChoice { system, light, dark }

@immutable
class HubSettings {
  const HubSettings({
    this.downloadPath = '/storage/emulated/0/Youpeak',
    this.wifiOnly = false,
    this.maxConcurrent = 3,
    this.backgroundPlay = false,
    this.theme = HubThemeChoice.system,
  });

  final String downloadPath;
  final bool wifiOnly;
  final int maxConcurrent;
  final bool backgroundPlay;
  final HubThemeChoice theme;

  HubSettings copyWith({String? downloadPath, bool? wifiOnly, int? maxConcurrent, bool? backgroundPlay, HubThemeChoice? theme}) => HubSettings(
        downloadPath: downloadPath ?? this.downloadPath,
        wifiOnly: wifiOnly ?? this.wifiOnly,
        maxConcurrent: maxConcurrent ?? this.maxConcurrent,
        backgroundPlay: backgroundPlay ?? this.backgroundPlay,
        theme: theme ?? this.theme,
      );
}

/// Currently playing audio shown in the mini-player.
@immutable
class NowPlaying {
  const NowPlaying({required this.item, this.playing = true, this.position = 0});

  final VideoItem item;
  final bool playing;

  /// Seconds elapsed.
  final int position;

  double get fraction => item.seconds == 0 ? 0 : (position / item.seconds).clamp(0, 1).toDouble();

  NowPlaying copyWith({bool? playing, int? position}) => NowPlaying(item: item, playing: playing ?? this.playing, position: position ?? this.position);
}
