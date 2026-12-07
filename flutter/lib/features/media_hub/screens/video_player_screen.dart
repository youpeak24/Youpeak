import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import 'package:youpeak/features/media_hub/data/mock_media_data.dart';
import 'package:youpeak/features/media_hub/models/media_models.dart';
import 'package:youpeak/features/media_hub/providers/media_hub_providers.dart';
import 'package:youpeak/features/media_hub/widgets/download_bottom_sheet.dart';
import 'package:youpeak/features/media_hub/widgets/hub_common.dart';
import 'package:youpeak/features/media_hub/widgets/video_card.dart';

/// 16:9 player on top, details + actions, then related videos.
class VideoPlayerScreen extends ConsumerStatefulWidget {
  const VideoPlayerScreen({super.key, required this.item});
  final VideoItem item;

  @override
  ConsumerState<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends ConsumerState<VideoPlayerScreen> {
  VideoPlayerController? _video;
  bool _failed = false;
  bool _controls = true;
  late bool _background;
  Timer? _hideTimer;
  late final NowPlayingNotifier _audio;

  @override
  void initState() {
    super.initState();
    _audio = ref.read(nowPlayingProvider.notifier);
    // The "Background audio" setting on the Me tab sets the default.
    _background = ref.read(settingsProvider).backgroundPlay;
    _init();
  }

  Future<void> _init() async {
    final controller = VideoPlayerController.networkUrl(Uri.parse(MockMediaData.sampleVideoUrl));
    try {
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      controller.addListener(() {
        if (mounted) setState(() {});
      });
      await controller.play();
      setState(() => _video = controller);
      _scheduleHide();
    } catch (_) {
      await controller.dispose();
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _video?.dispose();
    super.dispose();
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && (_video?.value.isPlaying ?? false)) setState(() => _controls = false);
    });
  }

  void _togglePlay() {
    final v = _video;
    if (v == null) return;
    v.value.isPlaying ? v.pause() : v.play();
    setState(() => _controls = true);
    _scheduleHide();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final item = widget.item;
    final related = MockMediaData.related(item);
    final saved = ref.watch(playlistsProvider.select((p) => p[PlaylistsNotifier.watchLater]?.contains(item) ?? false));

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        // Hand playback to the mini-player when background play is on.
        if (didPop && _background) _audio.play(item);
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Column(children: [
          _buildPlayer(cs, item),
          Expanded(
            child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item.title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, height: 1.3, color: cs.onSurface)),
                  const SizedBox(height: 6),
                  Text('${item.views} views • ${item.age} • ${item.duration}', style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
                  const SizedBox(height: 14),
                  Row(children: [
                    HubAvatar(item.avatar, size: 40),
                    const SizedBox(width: 12),
                    Expanded(child: Text(item.channel, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: cs.onSurface))),
                  ]),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton.icon(
                      onPressed: () => showDownloadSheet(context, item),
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('Download'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                      child: _ToggleChip(
                        icon: Icons.headphones_rounded,
                        label: 'Background play',
                        active: _background,
                        onTap: () {
                          setState(() => _background = !_background);
                          showHubSnack(context, _background ? 'Audio will keep playing in the mini-player when you leave' : 'Background play off', icon: Icons.headphones_rounded);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ToggleChip(
                        icon: saved ? Icons.watch_later_rounded : Icons.watch_later_outlined,
                        label: saved ? 'Saved' : 'Watch later',
                        active: saved,
                        onTap: () {
                          final added = ref.read(playlistsProvider.notifier).toggle(PlaylistsNotifier.watchLater, item);
                          showHubSnack(context, added ? 'Added to Watch Later' : 'Removed from Watch Later', icon: Icons.watch_later_rounded);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    _SquareIcon(icon: Icons.share_rounded, tooltip: 'Share', onTap: () => SharePlus.instance.share(ShareParams(text: '${item.title}\n${item.url}'))),
                    const SizedBox(width: 8),
                    _SquareIcon(icon: Icons.playlist_add_rounded, tooltip: 'Add to playlist', onTap: () => showPlaylistSheet(context, item)),
                  ]),
                  const SizedBox(height: 22),
                  Text('Related videos', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: cs.onSurface)),
                  const SizedBox(height: 10),
                ]),
              ),
              for (final r in related) _RelatedRow(item: r),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _buildPlayer(ColorScheme cs, VideoItem item) {
    final video = _video;
    final ready = video != null && video.value.isInitialized;
    return SafeArea(
      bottom: false,
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          color: Colors.black,
          child: GestureDetector(
            onTap: () {
              setState(() => _controls = !_controls);
              if (_controls) _scheduleHide();
            },
            child: Stack(fit: StackFit.expand, children: [
              if (ready) Center(child: AspectRatio(aspectRatio: video.value.aspectRatio, child: VideoPlayer(video))) else HubImage(item.thumbnail),
              if (!ready && !_failed) const Center(child: CircularProgressIndicator(color: Colors.white)),
              if (_failed) const Center(child: Text('Preview unavailable offline', style: TextStyle(color: Colors.white))),
              AnimatedOpacity(
                opacity: _controls || !ready ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: IgnorePointer(
                  ignoring: !(_controls || !ready),
                  child: Stack(fit: StackFit.expand, children: [
                    const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black54, Colors.transparent, Colors.black54]))),
                    Align(alignment: Alignment.topLeft, child: IconButton(tooltip: 'Back', icon: const Icon(Icons.arrow_back_rounded, color: Colors.white), onPressed: () => Navigator.of(context).maybePop())),
                    if (ready)
                      Center(
                        child: IconButton(
                          iconSize: 54,
                          tooltip: video.value.isPlaying ? 'Pause' : 'Play',
                          icon: Icon(video.value.isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded, color: Colors.white),
                          onPressed: _togglePlay,
                        ),
                      ),
                    if (ready)
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: Row(children: [
                          const SizedBox(width: 12),
                          Text(formatDuration(video.value.position.inSeconds), style: const TextStyle(color: Colors.white, fontSize: 12)),
                          Expanded(
                            child: SliderTheme(
                              data: SliderTheme.of(context).copyWith(trackHeight: 2.5, thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6)),
                              child: Slider(
                                value: video.value.position.inMilliseconds.clamp(0, video.value.duration.inMilliseconds).toDouble(),
                                max: video.value.duration.inMilliseconds.toDouble().clamp(1, double.infinity),
                                activeColor: cs.primary,
                                inactiveColor: Colors.white30,
                                onChanged: (v) => video.seekTo(Duration(milliseconds: v.round())),
                              ),
                            ),
                          ),
                          Text(formatDuration(video.value.duration.inSeconds), style: const TextStyle(color: Colors.white, fontSize: 12)),
                          const SizedBox(width: 12),
                        ]),
                      ),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  const _ToggleChip({required this.icon, required this.label, required this.active, required this.onTap});
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(color: active ? cs.primaryContainer : cs.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: active ? cs.primary : cs.outlineVariant)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 18, color: active ? cs.primary : cs.onSurfaceVariant),
          const SizedBox(width: 6),
          Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: active ? cs.onPrimaryContainer : cs.onSurface))),
        ]),
      ),
    );
  }
}

class _SquareIcon extends StatelessWidget {
  const _SquareIcon({required this.icon, required this.tooltip, required this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(width: 46, height: 46, decoration: BoxDecoration(color: cs.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: cs.outlineVariant)), child: Icon(icon, size: 20, color: cs.onSurface)),
      ),
    );
  }
}

class _RelatedRow extends StatelessWidget {
  const _RelatedRow({required this.item});
  final VideoItem item;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () {
        final theme = Theme.of(context);
        Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => Theme(data: theme, child: VideoPlayerScreen(item: item))));
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 132,
              height: 74,
              child: Stack(fit: StackFit.expand, children: [
                HubImage(item.thumbnail),
                Positioned(right: 5, bottom: 5, child: OverlayBadge(item.duration)),
              ]),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, height: 1.25, color: cs.onSurface)),
              const SizedBox(height: 4),
              Text(item.channel, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
              Text('${item.views} views • ${item.age}', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            ]),
          ),
          IconButton(tooltip: 'Download', visualDensity: VisualDensity.compact, icon: Icon(Icons.download_rounded, color: cs.onSurfaceVariant, size: 22), onPressed: () => showDownloadSheet(context, item)),
          IconButton(tooltip: 'More', visualDensity: VisualDensity.compact, icon: Icon(Icons.more_vert, color: cs.onSurfaceVariant, size: 20), onPressed: () => showVideoMenuSheet(context, item)),
        ]),
      ),
    );
  }
}
