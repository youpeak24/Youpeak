import 'dart:async';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youpeak/features/media_hub/data/mock_media_data.dart';
import 'package:youpeak/features/media_hub/models/media_models.dart';

// ─── Navigation ──────────────────────────────────────────────────────────────

/// 0 Home · 1 Music · 2 My Files · 3 Me
class HubTabNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void select(int index) => state = index;
}

final hubTabProvider = NotifierProvider<HubTabNotifier, int>(HubTabNotifier.new);

// ─── Feed ────────────────────────────────────────────────────────────────────

class CategoryNotifier extends Notifier<MediaCategory> {
  @override
  MediaCategory build() => MediaCategory.all;
  void select(MediaCategory c) => state = c;
}

final categoryProvider = NotifierProvider<CategoryNotifier, MediaCategory>(CategoryNotifier.new);

/// Bumped by pull-to-refresh to reshuffle the mock feed.
class FeedSeedNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void refresh() => state++;
}

final feedSeedProvider = NotifierProvider<FeedSeedNotifier, int>(FeedSeedNotifier.new);

/// Videos the person marked "Not interested".
class HiddenVideosNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => {};
  void hide(String id) => state = {...state, id};
  void restore(String id) => state = {...state}..remove(id);
}

final hiddenVideosProvider = NotifierProvider<HiddenVideosNotifier, Set<String>>(HiddenVideosNotifier.new);

final feedProvider = Provider<List<VideoItem>>((ref) {
  final category = ref.watch(categoryProvider);
  final hidden = ref.watch(hiddenVideosProvider);
  final seed = ref.watch(feedSeedProvider);
  var items = MockMediaData.feed.where((v) => !hidden.contains(v.id) && (category == MediaCategory.all || v.category == category)).toList();
  if (seed > 0) items = ([...items]..shuffle(Random(seed)));
  return items;
});

// ─── Playlists (Watch Later, Favorites, …) ───────────────────────────────────

class PlaylistsNotifier extends Notifier<Map<String, List<VideoItem>>> {
  static const watchLater = 'Watch Later';

  @override
  Map<String, List<VideoItem>> build() => {watchLater: [], 'Favorites': [], 'Chill Mix': []};

  bool contains(String list, VideoItem item) => state[list]?.contains(item) ?? false;

  /// Adds or removes [item]; returns `true` when it was added.
  bool toggle(String list, VideoItem item) {
    final current = [...(state[list] ?? const <VideoItem>[])];
    final added = !current.contains(item);
    added ? current.add(item) : current.remove(item);
    state = {...state, list: current};
    return added;
  }

  void create(String name) {
    final clean = name.trim();
    if (clean.isEmpty || state.containsKey(clean)) return;
    state = {...state, clean: []};
  }
}

final playlistsProvider = NotifierProvider<PlaylistsNotifier, Map<String, List<VideoItem>>>(PlaylistsNotifier.new);

// ─── Settings ────────────────────────────────────────────────────────────────

class SettingsNotifier extends Notifier<HubSettings> {
  @override
  HubSettings build() => const HubSettings();
  void update(HubSettings Function(HubSettings s) change) => state = change(state);
}

final settingsProvider = NotifierProvider<SettingsNotifier, HubSettings>(SettingsNotifier.new);

// ─── Downloads (simulated progress; no network transfer) ─────────────────────

class DownloadsNotifier extends Notifier<List<DownloadTask>> {
  Timer? _timer;
  bool _onWifi = true;
  int _ticks = 0;

  /// True while Wi-Fi-only is on and the device is not on Wi-Fi/Ethernet.
  bool get waitingForWifi => ref.read(settingsProvider).wifiOnly && !_onWifi;

  @override
  List<DownloadTask> build() {
    ref.onDispose(() => _timer?.cancel());
    return [];
  }

  /// Queues a download of [item] in [format] and returns the new task.
  DownloadTask start(VideoItem item, DownloadFormat format) {
    final task = DownloadTask(id: '${item.id}-${format.id}-${DateTime.now().microsecondsSinceEpoch}', item: item, format: format);
    state = [task, ...state];
    _refreshNetwork();
    _ensureTimer();
    return task;
  }

  bool isDownloaded(VideoItem item, DownloadFormat format) => state.any((t) => t.item == item && t.format.id == format.id);

  void pause(String id) => _set(id, (t) => t.copyWith(status: DownloadStatus.paused));

  void resume(String id) {
    _set(id, (t) => t.copyWith(status: DownloadStatus.queued));
    _ensureTimer();
  }

  void cancel(String id) => state = state.where((t) => t.id != id).toList();

  void moveToVault(String id, bool inVault) => _set(id, (t) => t.copyWith(inVault: inVault));

  void clearCompleted() => state = state.where((t) => !t.isDone).toList();

  void _set(String id, DownloadTask Function(DownloadTask t) change) {
    state = [for (final t in state) t.id == id ? change(t) : t];
  }

  void _ensureTimer() {
    _timer ??= Timer.periodic(const Duration(milliseconds: 300), (_) => _tick());
  }

  Future<void> _refreshNetwork() async {
    try {
      final Object result = await Connectivity().checkConnectivity();
      final results = result is List ? result : [result];
      _onWifi = results.any((r) => r == ConnectivityResult.wifi || r == ConnectivityResult.ethernet || r == ConnectivityResult.other);
    } catch (_) {
      _onWifi = true;
    }
  }

  void _tick() {
    if (++_ticks % 20 == 0) _refreshNetwork();
    final settings = ref.read(settingsProvider);
    final holdForWifi = settings.wifiOnly && !_onWifi;
    var running = 0;
    var anyActive = false;
    final next = <DownloadTask>[];
    for (final t in state) {
      if (t.status == DownloadStatus.queued || t.status == DownloadStatus.downloading) {
        anyActive = true;
        if (holdForWifi || running >= settings.maxConcurrent) {
          next.add(t.copyWith(status: DownloadStatus.queued));
          continue;
        }
        running++;
        final step = max(0.012, 1.6 * 0.3 / max(t.format.sizeMb, 0.1));
        final progress = (t.progress + step).clamp(0.0, 1.0).toDouble();
        next.add(t.copyWith(progress: progress, status: progress >= 1 ? DownloadStatus.completed : DownloadStatus.downloading));
      } else {
        next.add(t);
      }
    }
    state = next;
    if (!anyActive) {
      _timer?.cancel();
      _timer = null;
    }
  }
}

final downloadsProvider = NotifierProvider<DownloadsNotifier, List<DownloadTask>>(DownloadsNotifier.new);

final activeDownloadCountProvider = Provider<int>((ref) => ref.watch(downloadsProvider).where((t) => !t.isDone).length);

// ─── Private vault ───────────────────────────────────────────────────────────

class VaultPinNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void setPin(String pin) => state = pin;
}

final vaultPinProvider = NotifierProvider<VaultPinNotifier, String?>(VaultPinNotifier.new);

class VaultUnlockedNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void set(bool value) => state = value;
}

final vaultUnlockedProvider = NotifierProvider<VaultUnlockedNotifier, bool>(VaultUnlockedNotifier.new);

// ─── Browser: bookmarks + history ────────────────────────────────────────────

class BookmarksNotifier extends Notifier<List<SiteEntry>> {
  @override
  List<SiteEntry> build() => [
        MockMediaData.sites.firstWhere((s) => s.name == 'JioSaavn'),
        MockMediaData.sites.firstWhere((s) => s.name == 'Vimeo'),
      ];

  void add(SiteEntry site) {
    if (!state.contains(site)) state = [...state, site];
  }

  void remove(SiteEntry site) => state = state.where((s) => s != site).toList();
}

final bookmarksProvider = NotifierProvider<BookmarksNotifier, List<SiteEntry>>(BookmarksNotifier.new);

@immutable
class HistoryEntry {
  const HistoryEntry({required this.title, required this.url, required this.visitedAt});
  final String title;
  final String url;
  final DateTime visitedAt;
}

class HistoryNotifier extends Notifier<List<HistoryEntry>> {
  @override
  List<HistoryEntry> build() => [];

  void record(String title, String url) {
    if (url.isEmpty || url == 'about:blank') return;
    if (state.isNotEmpty && state.first.url == url) return;
    state = [HistoryEntry(title: title.isEmpty ? url : title, url: url, visitedAt: DateTime.now()), ...state].take(200).toList();
  }

  void remove(HistoryEntry e) => state = state.where((h) => h != e).toList();
  void clear() => state = [];
}

final historyProvider = NotifierProvider<HistoryNotifier, List<HistoryEntry>>(HistoryNotifier.new);

// ─── Audio mini-player (simulated clock) ─────────────────────────────────────

class NowPlayingNotifier extends Notifier<NowPlaying?> {
  Timer? _timer;

  @override
  NowPlaying? build() {
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  void play(VideoItem item) {
    state = NowPlaying(item: item);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void toggle() {
    final s = state;
    if (s == null) return;
    state = s.copyWith(playing: !s.playing, position: s.fraction >= 1 ? 0 : s.position);
  }

  void seek(double fraction) {
    final s = state;
    if (s == null) return;
    state = s.copyWith(position: (s.item.seconds * fraction).round());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    state = null;
  }

  void _tick() {
    final s = state;
    if (s == null || !s.playing) return;
    final pos = s.position + 1;
    state = pos >= s.item.seconds ? s.copyWith(playing: false, position: s.item.seconds) : s.copyWith(position: pos);
  }
}

final nowPlayingProvider = NotifierProvider<NowPlayingNotifier, NowPlaying?>(NowPlayingNotifier.new);

// ─── Rewards ─────────────────────────────────────────────────────────────────

class RewardPointsNotifier extends Notifier<int> {
  @override
  int build() => 120;
  void add(int points) => state += points;
}

final rewardPointsProvider = NotifierProvider<RewardPointsNotifier, int>(RewardPointsNotifier.new);
