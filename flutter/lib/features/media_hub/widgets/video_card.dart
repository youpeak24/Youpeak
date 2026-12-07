import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:youpeak/features/media_hub/models/media_models.dart';
import 'package:youpeak/features/media_hub/providers/media_hub_providers.dart';
import 'package:youpeak/features/media_hub/screens/video_player_screen.dart';
import 'package:youpeak/features/media_hub/widgets/download_bottom_sheet.dart';
import 'package:youpeak/features/media_hub/widgets/hub_common.dart';

void openVideo(BuildContext context, VideoItem item) => pushHub(context, VideoPlayerScreen(item: item));

/// Feed card: 16:9 thumbnail with overlays, then avatar / title / actions.
class VideoCard extends ConsumerWidget {
  const VideoCard({super.key, required this.item});
  final VideoItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final saved = ref.watch(playlistsProvider.select((p) => p[PlaylistsNotifier.watchLater]?.contains(item) ?? false));

    void toggleWatchLater() {
      final added = ref.read(playlistsProvider.notifier).toggle(PlaylistsNotifier.watchLater, item);
      showHubSnack(
        context,
        added ? 'Added to Watch Later' : 'Removed from Watch Later',
        icon: added ? Icons.watch_later_rounded : Icons.remove_circle_outline_rounded,
        actionLabel: 'UNDO',
        onAction: () => ref.read(playlistsProvider.notifier).toggle(PlaylistsNotifier.watchLater, item),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(
          aspectRatio: 16 / 9,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Stack(fit: StackFit.expand, children: [
              GestureDetector(onTap: () => openVideo(context, item), child: HubImage(item.thumbnail)),
              Positioned(
                top: 10,
                left: 10,
                child: Semantics(
                  button: true,
                  label: saved ? 'Remove from Watch Later' : 'Add to Watch Later',
                  child: GestureDetector(
                    onTap: toggleWatchLater,
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(6)),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: Icon(saved ? Icons.check_rounded : Icons.add_rounded, key: ValueKey(saved), color: Colors.white, size: 18),
                      ),
                    ),
                  ),
                ),
              ),
              Center(
                child: GestureDetector(
                  onTap: () => openVideo(context, item),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.35), shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: 0.55))),
                    child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 28),
                  ),
                ),
              ),
              Positioned(left: 10, bottom: 10, child: OverlayBadge(item.views)),
              Positioned(right: 10, bottom: 10, child: OverlayBadge(item.duration)),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          HubAvatar(item.avatar),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => openVideo(context, item),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, height: 1.3, color: cs.onSurface)),
                const SizedBox(height: 4),
                Text(item.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
              ]),
            ),
          ),
          IconButton(
            tooltip: 'Download',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            padding: EdgeInsets.zero,
            icon: Icon(Icons.download_rounded, color: cs.onSurfaceVariant),
            onPressed: () => showDownloadSheet(context, item),
          ),
          IconButton(
            tooltip: 'More',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 36),
            padding: EdgeInsets.zero,
            icon: Icon(Icons.more_vert, color: cs.onSurfaceVariant),
            onPressed: () => showVideoMenuSheet(context, item),
          ),
        ]),
      ]),
    );
  }
}

Future<void> showVideoMenuSheet(BuildContext context, VideoItem item) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    builder: (_) => _VideoMenuSheet(item: item, hostContext: context),
  );
}

class _VideoMenuSheet extends ConsumerWidget {
  const _VideoMenuSheet({required this.item, required this.hostContext});
  final VideoItem item;
  final BuildContext hostContext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;

    Widget tile(IconData icon, String label, VoidCallback onTap) => ListTile(
          leading: Icon(icon, color: cs.onSurface),
          title: Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface)),
          onTap: () {
            Navigator.of(context).pop();
            onTap();
          },
        );

    final notifier = ref.read(nowPlayingProvider.notifier);
    final hidden = ref.read(hiddenVideosProvider.notifier);

    return SafeArea(
      top: false,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        SheetHeader(title: item.title, subtitle: item.subtitle),
        tile(Icons.headphones_rounded, 'Play in Background (Audio)', () {
          notifier.play(item);
          if (hostContext.mounted) showHubSnack(hostContext, 'Playing audio in the mini-player', icon: Icons.headphones_rounded);
        }),
        tile(Icons.share_rounded, 'Share Link', () => SharePlus.instance.share(ShareParams(text: '${item.title}\n${item.url}'))),
        tile(Icons.link_rounded, 'Copy URL', () {
          if (hostContext.mounted) copyToClipboard(hostContext, item.url);
        }),
        tile(Icons.playlist_add_rounded, 'Add to Playlist', () {
          if (hostContext.mounted) showPlaylistSheet(hostContext, item);
        }),
        tile(Icons.visibility_off_outlined, 'Not Interested', () {
          hidden.hide(item.id);
          if (hostContext.mounted) {
            showHubSnack(hostContext, "Got it — we'll show less like this", icon: Icons.visibility_off_rounded, actionLabel: 'UNDO', onAction: () => hidden.restore(item.id));
          }
        }),
        const SizedBox(height: 8),
      ]),
    );
  }
}

Future<void> showPlaylistSheet(BuildContext context, VideoItem item) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _PlaylistSheet(item: item),
  );
}

class _PlaylistSheet extends ConsumerWidget {
  const _PlaylistSheet({required this.item});
  final VideoItem item;

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New playlist'),
        content: TextField(controller: controller, autofocus: true, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'Playlist name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Create')),
        ],
      ),
    );
    if (name != null && name.trim().isNotEmpty) {
      ref.read(playlistsProvider.notifier)
        ..create(name)
        ..toggle(name.trim(), item);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final playlists = ref.watch(playlistsProvider);
    return SafeArea(
      top: false,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SheetHeader(title: 'Add to playlist'),
        Flexible(
          child: ListView(shrinkWrap: true, children: [
            for (final entry in playlists.entries)
              CheckboxListTile(
                value: entry.value.contains(item),
                activeColor: cs.primary,
                checkColor: cs.onPrimary,
                controlAffinity: ListTileControlAffinity.trailing,
                secondary: Icon(entry.key == PlaylistsNotifier.watchLater ? Icons.watch_later_outlined : Icons.queue_music_rounded, color: cs.onSurfaceVariant),
                title: Text(entry.key, style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface)),
                subtitle: Text('${entry.value.length} videos', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                onChanged: (_) => ref.read(playlistsProvider.notifier).toggle(entry.key, item),
              ),
            ListTile(
              leading: Icon(Icons.add_rounded, color: cs.primary),
              title: Text('New playlist', style: TextStyle(fontWeight: FontWeight.w700, color: cs.primary)),
              onTap: () => _create(context, ref),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
          child: SizedBox(width: double.infinity, height: 48, child: FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Done'))),
        ),
      ]),
    );
  }
}
