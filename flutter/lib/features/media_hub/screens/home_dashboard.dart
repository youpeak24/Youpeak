import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youpeak/features/media_hub/models/media_models.dart';
import 'package:youpeak/features/media_hub/providers/media_hub_providers.dart';
import 'package:youpeak/features/media_hub/screens/browser_screen.dart';
import 'package:youpeak/features/media_hub/screens/rewards_screen.dart';
import 'package:youpeak/features/media_hub/screens/shorts_screen.dart';
import 'package:youpeak/features/media_hub/screens/sites_screen.dart';
import 'package:youpeak/features/media_hub/widgets/hub_common.dart';
import 'package:youpeak/features/media_hub/widgets/platform_tiles.dart';
import 'package:youpeak/features/media_hub/widgets/tools_sheet.dart';
import 'package:youpeak/features/media_hub/widgets/video_card.dart';

/// Home tab: sticky search header + chips, then platforms row and the feed.
class HomeDashboard extends ConsumerWidget {
  const HomeDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final feed = ref.watch(feedProvider);
    final category = ref.watch(categoryProvider);

    return Material(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        bottom: false,
        child: Column(children: [
          const _SearchHeader(),
          const _ChipsRow(),
          Expanded(
            child: RefreshIndicator(
              color: theme.colorScheme.primary,
              onRefresh: () async {
                ref.read(feedSeedProvider.notifier).refresh();
                await Future<void>.delayed(const Duration(milliseconds: 500));
              },
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 24),
                itemCount: feed.isEmpty ? 2 : feed.length + 1,
                itemBuilder: (context, i) {
                  if (i == 0) return const _PlatformsRow();
                  if (feed.isEmpty) {
                    return HubEmpty(
                      icon: Icons.video_library_outlined,
                      title: 'Nothing in ${category.label} right now',
                      message: 'Pull down to refresh or pick another category.',
                      action: OutlinedButton(onPressed: () => ref.read(categoryProvider.notifier).select(MediaCategory.all), child: const Text('Show all')),
                    );
                  }
                  return VideoCard(key: ValueKey(feed[i - 1].id), item: feed[i - 1]);
                },
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _SearchHeader extends ConsumerWidget {
  const _SearchHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final hasActive = ref.watch(activeDownloadCountProvider) > 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 4),
      child: Row(children: [
        Expanded(
          child: Semantics(
            button: true,
            label: 'Search or enter url',
            child: GestureDetector(
              onTap: () => pushHub(context, const SearchAndBrowserScreen(autofocus: true)),
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
                  boxShadow: softShadow(context),
                ),
                child: Row(children: [
                  Icon(Icons.search_rounded, color: cs.onSurfaceVariant, size: 22),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Search or enter url', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, color: cs.onSurfaceVariant))),
                ]),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        // Mini-games / rewards avatar.
        Semantics(
          button: true,
          label: 'Mini games and rewards',
          child: GestureDetector(
            onTap: () => pushHub(context, const RewardsScreen()),
            child: Container(
              width: 36,
              height: 36,
              padding: const EdgeInsets.all(1.5),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(11), border: Border.all(color: cs.primary, width: 1.6)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: DecoratedBox(
                  decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [cs.primary, cs.secondary])),
                  child: Icon(Icons.sports_esports_rounded, color: cs.onPrimary, size: 19),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        IconButton(
          tooltip: 'Quick tools',
          visualDensity: VisualDensity.compact,
          onPressed: () => showToolsSheet(context),
          icon: _FourSquareIcon(colors: [cs.primary, cs.tertiary, cs.secondary, cs.primaryContainer]),
        ),
        IconButton(
          tooltip: 'Downloads',
          visualDensity: VisualDensity.compact,
          onPressed: () => ref.read(hubTabProvider.notifier).select(2),
          icon: Stack(clipBehavior: Clip.none, children: [
            Icon(Icons.download_rounded, color: cs.onSurface, size: 26),
            if (hasActive) const Positioned(right: -1, top: -1, child: NotifDot(size: 8)),
          ]),
        ),
      ]),
    );
  }
}

class _FourSquareIcon extends StatelessWidget {
  const _FourSquareIcon({required this.colors});
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget sq(Color c) => Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3.5), border: c == cs.primaryContainer ? Border.all(color: cs.primary.withValues(alpha: 0.5), width: 0.8) : null),
        );
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(mainAxisSize: MainAxisSize.min, children: [sq(colors[0]), const SizedBox(width: 3), sq(colors[1])]),
      const SizedBox(height: 3),
      Row(mainAxisSize: MainAxisSize.min, children: [sq(colors[2]), const SizedBox(width: 3), sq(colors[3])]),
    ]);
  }
}

class _ChipsRow extends ConsumerWidget {
  const _ChipsRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final selected = ref.watch(categoryProvider);

    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // Shorts pill with a notification dot on its top-right edge.
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Stack(clipBehavior: Clip.none, children: [
              GestureDetector(
                onTap: () => pushHub(context, const ShortsPlayerScreen()),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
                    boxShadow: softShadow(context),
                  ),
                  child: Row(children: [
                    Icon(Icons.slow_motion_video_rounded, size: 18, color: cs.primary),
                    const SizedBox(width: 6),
                    Text('Shorts', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: cs.onSurface)),
                  ]),
                ),
              ),
              const Positioned(right: -1, top: -1, child: NotifDot()),
            ]),
          ),
          for (final c in MediaCategory.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _CategoryChip(label: c.label, active: c == selected, onTap: () => ref.read(categoryProvider.notifier).select(c)),
            ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label, required this.active, required this.onTap});
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? cs.onSurface : cs.surface,
            borderRadius: BorderRadius.circular(20),
            border: active ? null : Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
            boxShadow: active ? null : softShadow(context),
          ),
          child: Text(label, style: TextStyle(fontSize: 13.5, fontWeight: active ? FontWeight.w800 : FontWeight.w600, color: active ? cs.surface : cs.onSurface)),
        ),
      ),
    );
  }
}

class _PlatformsRow extends StatelessWidget {
  const _PlatformsRow();

  @override
  Widget build(BuildContext context) {
    void browse(String url) => pushHub(context, SearchAndBrowserScreen(initialInput: url));
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 18),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        PlatformTile(label: 'Youtube', face: const YoutubeFace(), onTap: () => browse('https://m.youtube.com')),
        PlatformTile(label: 'Instagram', face: const InstagramFace(), onTap: () => browse('https://www.instagram.com')),
        PlatformTile(label: 'Facebook', face: const FacebookFace(), onTap: () => browse('https://m.facebook.com')),
        PlatformTile(label: 'Google', face: const GoogleFace(), onTap: () => browse('https://www.google.com')),
        PlatformTile(label: 'Sites', face: const SitesFace(), onTap: () => pushHub(context, const SitesDirectoryScreen())),
      ]),
    );
  }
}
