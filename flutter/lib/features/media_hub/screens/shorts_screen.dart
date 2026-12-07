import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import 'package:youpeak/features/media_hub/data/mock_media_data.dart';
import 'package:youpeak/features/media_hub/models/media_models.dart';
import 'package:youpeak/features/media_hub/providers/media_hub_providers.dart';
import 'package:youpeak/features/media_hub/widgets/download_bottom_sheet.dart';
import 'package:youpeak/features/media_hub/widgets/hub_common.dart';

/// Full-screen vertical pager (TikTok / Reels style). Only the visible page
/// holds a video controller; other pages show their poster frame.
class ShortsPlayerScreen extends ConsumerStatefulWidget {
  const ShortsPlayerScreen({super.key, this.startIndex = 0});
  final int startIndex;

  @override
  ConsumerState<ShortsPlayerScreen> createState() => _ShortsPlayerScreenState();
}

class _ShortsPlayerScreenState extends ConsumerState<ShortsPlayerScreen> {
  late final PageController _pages = PageController(initialPage: widget.startIndex);
  final List<VideoItem> _shorts = MockMediaData.shorts;
  VideoPlayerController? _video;
  int _index = 0;
  int _token = 0;
  bool _muted = false;
  bool _failed = false;
  final Set<String> _liked = {};

  @override
  void initState() {
    super.initState();
    _index = widget.startIndex;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _load(_index);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _video?.dispose();
    _pages.dispose();
    super.dispose();
  }

  Future<void> _load(int index) async {
    final token = ++_token;
    final old = _video;
    setState(() {
      _video = null;
      _failed = false;
    });
    // Dispose only after the frame that unmounts its VideoPlayer widget.
    if (old != null) WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    final controller = VideoPlayerController.networkUrl(Uri.parse(MockMediaData.sampleShortUrl));
    try {
      await controller.initialize();
      if (!mounted || token != _token) {
        await controller.dispose();
        return;
      }
      await controller.setLooping(true);
      await controller.setVolume(_muted ? 0 : 1);
      await controller.play();
      setState(() => _video = controller);
    } catch (_) {
      await controller.dispose();
      if (mounted && token == _token) setState(() => _failed = true);
    }
  }

  void _togglePlay() {
    final v = _video;
    if (v == null) return;
    setState(() => v.value.isPlaying ? v.pause() : v.play());
  }

  void _toggleMute() {
    setState(() => _muted = !_muted);
    _video?.setVolume(_muted ? 0 : 1);
  }

  void _comments(VideoItem item) {
    showModalBottomSheet<void>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => _CommentsSheet(item: item));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // Watched here (not in itemBuilder, which runs during layout).
    final watchLater = ref.watch(playlistsProvider.select((p) => p[PlaylistsNotifier.watchLater] ?? const <VideoItem>[]));
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        PageView.builder(
          controller: _pages,
          scrollDirection: Axis.vertical,
          itemCount: _shorts.length,
          onPageChanged: (i) {
            setState(() => _index = i);
            _load(i);
          },
          itemBuilder: (context, i) {
            final item = _shorts[i];
            final active = i == _index;
            final saved = watchLater.contains(item);
            final video = active ? _video : null;
            return GestureDetector(
              onTap: _togglePlay,
              child: Stack(fit: StackFit.expand, children: [
                HubImage(item.thumbnail),
                if (video != null && video.value.isInitialized)
                  FittedBox(fit: BoxFit.cover, child: SizedBox(width: video.value.size.width, height: video.value.size.height, child: VideoPlayer(video))),
                if (active && video == null && !_failed) const Center(child: CircularProgressIndicator(color: Colors.white)),
                if (active && _failed)
                  Center(child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)), child: const Text('Preview unavailable offline', style: TextStyle(color: Colors.white)))),
                const DecoratedBox(
                  decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black38, Colors.transparent, Colors.transparent, Colors.black87], stops: [0, 0.2, 0.55, 1])),
                ),
                if (active && video != null && !video.value.isPlaying) const Center(child: Icon(Icons.play_arrow_rounded, size: 84, color: Colors.white70)),
                Positioned(
                  right: 12,
                  bottom: 36,
                  child: Column(children: [
                    _Action(
                      icon: _liked.contains(item.id) ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      label: item.views,
                      color: _liked.contains(item.id) ? cs.primary : Colors.white,
                      onTap: () => setState(() => _liked.contains(item.id) ? _liked.remove(item.id) : _liked.add(item.id)),
                    ),
                    _Action(icon: Icons.chat_bubble_outline_rounded, label: 'Chat', onTap: () => _comments(item)),
                    _Action(
                      icon: saved ? Icons.watch_later_rounded : Icons.watch_later_outlined,
                      label: 'Later',
                      color: saved ? cs.primary : Colors.white,
                      onTap: () {
                        final added = ref.read(playlistsProvider.notifier).toggle(PlaylistsNotifier.watchLater, item);
                        showHubSnack(context, added ? 'Added to Watch Later' : 'Removed from Watch Later', icon: Icons.watch_later_rounded);
                      },
                    ),
                    _Action(icon: Icons.share_rounded, label: 'Share', onTap: () => SharePlus.instance.share(ShareParams(text: '${item.title}\n${item.url}'))),
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
                      child: IconButton(
                        tooltip: 'Download',
                        icon: Icon(Icons.download_rounded, color: cs.onPrimary),
                        onPressed: () => showDownloadSheet(context, item),
                      ),
                    ),
                  ]),
                ),
                Positioned(
                  left: 16,
                  right: 84,
                  bottom: 36,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Row(children: [
                      HubAvatar(item.avatar, size: 36),
                      const SizedBox(width: 10),
                      Flexible(child: Text(item.channel, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15))),
                    ]),
                    const SizedBox(height: 10),
                    Text(item.title, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.35)),
                  ]),
                ),
              ]),
            );
          },
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(children: [
              IconButton(tooltip: 'Back', icon: const Icon(Icons.arrow_back_rounded, color: Colors.white), onPressed: () => Navigator.of(context).pop()),
              const Text('Shorts', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              const Spacer(),
              IconButton(tooltip: _muted ? 'Unmute' : 'Mute', icon: Icon(_muted ? Icons.volume_off_rounded : Icons.volume_up_rounded, color: Colors.white), onPressed: _toggleMute),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap, this.color = Colors.white});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: color, size: 30, shadows: const [Shadow(blurRadius: 6, color: Colors.black54)]),
            const SizedBox(height: 3),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700, shadows: [Shadow(blurRadius: 6, color: Colors.black54)])),
          ]),
        ),
      );
}

class _CommentsSheet extends StatefulWidget {
  const _CommentsSheet({required this.item});
  final VideoItem item;

  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  final _input = TextEditingController();
  final List<(String, String)> _comments = [
    ('Karthik', 'This is gold 🔥'),
    ('Divya', 'Played it on loop all evening'),
    ('Arun', 'Where was this shot?'),
  ];

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _post() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    setState(() => _comments.insert(0, ('You', text)));
    _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SheetHeader(title: 'Comments', subtitle: widget.item.title),
          Flexible(
            child: ListView(shrinkWrap: true, children: [
              for (final c in _comments)
                ListTile(
                  leading: CircleAvatar(backgroundColor: cs.primaryContainer, child: Text(c.$1[0], style: TextStyle(color: cs.onPrimaryContainer, fontWeight: FontWeight.w800))),
                  title: Text(c.$1, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: cs.onSurface)),
                  subtitle: Text(c.$2, style: TextStyle(color: cs.onSurfaceVariant)),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
            child: Row(children: [
              Expanded(child: TextField(controller: _input, onSubmitted: (_) => _post(), decoration: const InputDecoration(hintText: 'Add a comment…'))),
              IconButton(tooltip: 'Post', icon: Icon(Icons.send_rounded, color: cs.primary), onPressed: _post),
            ]),
          ),
        ]),
      ),
    );
  }
}
