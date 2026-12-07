import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youpeak/features/media_hub/data/mock_media_data.dart';
import 'package:youpeak/features/media_hub/models/media_models.dart';
import 'package:youpeak/features/media_hub/providers/media_hub_providers.dart';
import 'package:youpeak/features/media_hub/widgets/download_bottom_sheet.dart';
import 'package:youpeak/features/media_hub/widgets/hub_common.dart';
import 'package:youpeak/features/media_hub/widgets/video_card.dart';

/// Music tab: downloaded audio plus trending audio charts. Playback shows in
/// the mini-player docked above the bottom navigation.
class MusicScreen extends ConsumerWidget {
  const MusicScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final downloads = ref.watch(downloadsProvider).where((t) => t.isDone && t.isAudio && !t.inVault).toList();
    final nowPlaying = ref.watch(nowPlayingProvider);
    final notifier = ref.read(nowPlayingProvider.notifier);
    final charts = MockMediaData.feed.where((v) => v.category == MediaCategory.music || v.category == MediaCategory.trending).toList();

    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        bottom: false,
        child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
            child: Row(children: [
              Expanded(child: Text('Music', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: cs.onSurface))),
              FilledButton.icon(
                onPressed: () => notifier.play(downloads.isNotEmpty ? downloads.first.item : charts.first),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 40), padding: const EdgeInsets.symmetric(horizontal: 16)),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Play all'),
              ),
            ]),
          ),
          _SectionTitle('Your downloads', trailing: downloads.isEmpty ? null : '${downloads.length} songs'),
          if (downloads.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(16)),
                child: Row(children: [
                  Icon(Icons.download_for_offline_rounded, color: cs.onPrimaryContainer, size: 30),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Download any chart song as MP3 or M4A and it appears here for offline listening.', style: TextStyle(fontSize: 13, height: 1.35, color: cs.onPrimaryContainer))),
                ]),
              ),
            )
          else
            SizedBox(
              height: 168,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: downloads.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, i) {
                  final item = downloads[i].item;
                  final playing = nowPlaying?.item == item && nowPlaying!.playing;
                  return GestureDetector(
                    onTap: () => notifier.play(item),
                    child: SizedBox(
                      width: 120,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: SizedBox(
                            width: 120,
                            height: 120,
                            child: Stack(fit: StackFit.expand, children: [
                              HubImage(item.thumbnail, fallbackIcon: Icons.music_note_rounded),
                              Container(color: Colors.black26),
                              Center(child: Icon(playing ? Icons.graphic_eq_rounded : Icons.play_circle_fill_rounded, color: Colors.white, size: 36)),
                            ]),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: cs.onSurface)),
                        Text(item.channel, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant)),
                      ]),
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 8),
          const _SectionTitle('Trending audio charts'),
          for (var i = 0; i < charts.length; i++)
            _ChartRow(
              rank: i + 1,
              item: charts[i],
              playing: nowPlaying?.item == charts[i] && nowPlaying!.playing,
              current: nowPlaying?.item == charts[i],
            ),
        ]),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.trailing});
  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
      child: Row(children: [
        Expanded(child: Text(text, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: cs.onSurface))),
        if (trailing != null) Text(trailing!, style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
      ]),
    );
  }
}

class _ChartRow extends ConsumerWidget {
  const _ChartRow({required this.rank, required this.item, required this.playing, required this.current});
  final int rank;
  final VideoItem item;
  final bool playing;
  final bool current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final notifier = ref.read(nowPlayingProvider.notifier);
    return InkWell(
      onTap: () => current ? notifier.toggle() : notifier.play(item),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 8, 6),
        child: Row(children: [
          SizedBox(width: 26, child: Text('$rank', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: rank <= 3 ? cs.primary : cs.onSurfaceVariant))),
          ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 52, height: 52, child: HubImage(item.thumbnail, fallbackIcon: Icons.music_note_rounded))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: current ? cs.primary : cs.onSurface)),
              const SizedBox(height: 2),
              Text('${item.channel} • ${item.views} plays • ${item.duration}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            ]),
          ),
          IconButton(
            tooltip: playing ? 'Pause' : 'Play',
            icon: Icon(playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_outline_rounded, color: cs.primary, size: 30),
            onPressed: () => current ? notifier.toggle() : notifier.play(item),
          ),
          IconButton(tooltip: 'Download audio', visualDensity: VisualDensity.compact, icon: Icon(Icons.download_rounded, color: cs.onSurfaceVariant, size: 22), onPressed: () => showDownloadSheet(context, item, initialKind: FormatKind.audio)),
          IconButton(tooltip: 'More', visualDensity: VisualDensity.compact, icon: Icon(Icons.more_vert, color: cs.onSurfaceVariant, size: 20), onPressed: () => showVideoMenuSheet(context, item)),
        ]),
      ),
    );
  }
}
