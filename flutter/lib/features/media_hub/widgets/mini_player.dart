import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youpeak/features/media_hub/providers/media_hub_providers.dart';
import 'package:youpeak/features/media_hub/widgets/download_bottom_sheet.dart';
import 'package:youpeak/features/media_hub/models/media_models.dart';
import 'package:youpeak/features/media_hub/widgets/hub_common.dart';

/// Compact audio player docked above the bottom navigation on every tab.
class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final np = ref.watch(nowPlayingProvider);
    final cs = Theme.of(context).colorScheme;
    final notifier = ref.read(nowPlayingProvider.notifier);

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.bottomCenter,
      child: np == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Material(
                color: cs.surface,
                elevation: 3,
                shadowColor: Theme.of(context).shadowColor.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => showNowPlayingSheet(context),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 4, 6),
                      child: Row(children: [
                        ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 44, height: 44, child: HubImage(np.item.thumbnail, fallbackIcon: Icons.music_note_rounded))),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(np.item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: cs.onSurface)),
                            Text(np.item.channel, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant)),
                          ]),
                        ),
                        IconButton(
                          tooltip: np.playing ? 'Pause' : 'Play',
                          icon: Icon(np.playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded, size: 34, color: cs.primary),
                          onPressed: notifier.toggle,
                        ),
                        IconButton(tooltip: 'Close player', icon: Icon(Icons.close_rounded, color: cs.onSurfaceVariant), onPressed: notifier.stop),
                      ]),
                    ),
                    LinearProgressIndicator(value: np.fraction, minHeight: 3, backgroundColor: cs.surfaceContainerHigh, color: cs.primary),
                  ]),
                ),
              ),
            ),
    );
  }
}

Future<void> showNowPlayingSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _NowPlayingSheet(hostContext: context),
  );
}

class _NowPlayingSheet extends ConsumerWidget {
  const _NowPlayingSheet({required this.hostContext});
  final BuildContext hostContext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final np = ref.watch(nowPlayingProvider);
    final cs = Theme.of(context).colorScheme;
    final notifier = ref.read(nowPlayingProvider.notifier);
    if (np == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
      });
      return const SizedBox(height: 120);
    }
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SheetHeader(),
          ClipRRect(borderRadius: BorderRadius.circular(20), child: AspectRatio(aspectRatio: 1, child: HubImage(np.item.thumbnail, fallbackIcon: Icons.music_note_rounded))),
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(np.item.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: cs.onSurface)),
          ),
          const SizedBox(height: 2),
          Align(alignment: Alignment.centerLeft, child: Text(np.item.channel, style: TextStyle(color: cs.onSurfaceVariant))),
          Slider(value: np.fraction, onChanged: notifier.seek, activeColor: cs.primary),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(formatDuration(np.position), style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            Text(np.item.duration, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          ]),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(iconSize: 30, tooltip: 'Back 10s', icon: const Icon(Icons.replay_10_rounded), onPressed: () => notifier.seek((np.fraction - 10 / np.item.seconds).clamp(0, 1))),
            const SizedBox(width: 12),
            IconButton.filled(
              iconSize: 38,
              tooltip: np.playing ? 'Pause' : 'Play',
              style: IconButton.styleFrom(backgroundColor: cs.primary, foregroundColor: cs.onPrimary),
              icon: Icon(np.playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
              onPressed: notifier.toggle,
            ),
            const SizedBox(width: 12),
            IconButton(iconSize: 30, tooltip: 'Forward 10s', icon: const Icon(Icons.forward_10_rounded), onPressed: () => notifier.seek((np.fraction + 10 / np.item.seconds).clamp(0, 1))),
          ]),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () {
              final item = np.item;
              Navigator.of(context).pop();
              if (hostContext.mounted) showDownloadSheet(hostContext, item, initialKind: FormatKind.audio);
            },
            icon: const Icon(Icons.download_rounded),
            label: const Text('Download audio'),
          ),
        ]),
      ),
    );
  }
}
