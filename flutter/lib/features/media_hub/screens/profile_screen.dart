import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youpeak/features/media_hub/data/mock_media_data.dart';
import 'package:youpeak/features/media_hub/models/media_models.dart';
import 'package:youpeak/features/media_hub/providers/media_hub_providers.dart';
import 'package:youpeak/features/media_hub/screens/library_screens.dart';
import 'package:youpeak/features/media_hub/screens/rewards_screen.dart';
import 'package:youpeak/features/media_hub/widgets/hub_common.dart';

/// "Me" tab: profile summary, download settings, browser data, theme.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);
    final tasks = ref.watch(downloadsProvider);
    final done = tasks.where((t) => t.isDone).toList();
    final usedMb = done.fold<double>(0, (sum, t) => sum + t.format.sizeMb);
    final points = ref.watch(rewardPointsProvider);
    final history = ref.watch(historyProvider).length;
    final bookmarks = ref.watch(bookmarksProvider).length;

    Widget section(String title) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 6),
          child: Text(title.toUpperCase(), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 0.7, color: cs.onSurfaceVariant)),
        );

    Widget card(List<Widget> children) => Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), boxShadow: softShadow(context)),
          // Material (not a coloured DecoratedBox) so the ListTiles' ink shows.
          child: Material(
            color: cs.surface,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: cs.outlineVariant)),
            child: Column(children: children),
          ),
        );

    Widget tile(IconData icon, String title, {String? subtitle, Widget? trailing, VoidCallback? onTap}) => ListTile(
          leading: Container(width: 38, height: 38, decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(11)), child: Icon(icon, size: 20, color: cs.onPrimaryContainer)),
          title: Text(title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: cs.onSurface)),
          subtitle: subtitle == null ? null : Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          trailing: trailing ?? (onTap == null ? null : Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant)),
          onTap: onTap,
        );

    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        bottom: false,
        child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
            child: Row(children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [cs.primary, cs.secondary])),
                child: Icon(Icons.person_rounded, color: cs.onPrimary, size: 34),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Youpeak User', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: cs.onSurface)),
                  const SizedBox(height: 2),
                  Text('$points reward points', style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
                ]),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(children: [
              _Stat(value: '${done.length}', label: 'Downloaded'),
              const SizedBox(width: 10),
              _Stat(value: usedMb >= 1024 ? '${(usedMb / 1024).toStringAsFixed(1)} GB' : '${usedMb.toStringAsFixed(0)} MB', label: 'Used'),
              const SizedBox(width: 10),
              _Stat(value: '$bookmarks', label: 'Bookmarks'),
            ]),
          ),
          section('Downloads'),
          card([
            tile(Icons.folder_open_rounded, 'Download path', subtitle: settings.downloadPath, onTap: () => _pickPath(context, settings.downloadPath, (p) => settingsNotifier.update((s) => s.copyWith(downloadPath: p)))),
            tile(Icons.wifi_rounded, 'Wi-Fi only', subtitle: 'Pause downloads on mobile data', trailing: Switch(value: settings.wifiOnly, onChanged: (v) => settingsNotifier.update((s) => s.copyWith(wifiOnly: v)))),
            tile(
              Icons.format_list_numbered_rounded,
              'Max concurrent downloads',
              subtitle: 'Others wait in the queue',
              trailing: SegmentedButton<int>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: [for (final n in [1, 2, 3, 5]) ButtonSegment(value: n, label: Text('$n'))],
                selected: {settings.maxConcurrent},
                onSelectionChanged: (s) => settingsNotifier.update((v) => v.copyWith(maxConcurrent: s.first)),
              ),
            ),
            tile(Icons.headphones_rounded, 'Background audio', subtitle: 'Keep audio playing in the mini-player', trailing: Switch(value: settings.backgroundPlay, onChanged: (v) => settingsNotifier.update((s) => s.copyWith(backgroundPlay: v)))),
          ]),
          section('Browser'),
          card([
            tile(Icons.history_rounded, 'Browser history', subtitle: '$history pages', onTap: () => pushHub(context, const BrowserHistoryScreen())),
            tile(Icons.bookmark_rounded, 'Bookmarks', subtitle: '$bookmarks saved', onTap: () => pushHub(context, const BookmarksScreen())),
          ]),
          section('Appearance'),
          card([
            tile(Icons.palette_rounded, 'App theme', subtitle: switch (settings.theme) {
              HubThemeChoice.system => 'Follow system',
              HubThemeChoice.light => 'Light',
              HubThemeChoice.dark => 'Dark',
            }, onTap: () => _pickTheme(context, settings.theme, (t) => settingsNotifier.update((s) => s.copyWith(theme: t)))),
          ]),
          section('More'),
          card([
            tile(Icons.card_giftcard_rounded, 'Games & rewards', subtitle: 'Spin, check in, play', onTap: () => pushHub(context, const RewardsScreen())),
            tile(Icons.cleaning_services_rounded, 'Clear browsing data', subtitle: 'History and finished-download list', onTap: () => _confirmClear(context, ref)),
            tile(Icons.info_outline_rounded, 'About Youpeak', onTap: () => showAboutDialog(context: context, applicationName: 'Youpeak', applicationVersion: '1.0.0', applicationLegalese: 'Download only content you own or have permission to save.')),
          ]),
        ]),
      ),
    );
  }

  Future<void> _pickPath(BuildContext context, String current, ValueChanged<String> onPick) {
    return showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        return SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SheetHeader(title: 'Download path'),
            for (final p in MockMediaData.downloadPaths)
              ListTile(
                leading: Icon(p == current ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: p == current ? cs.primary : cs.onSurfaceVariant),
                title: Text(p, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: cs.onSurface)),
                onTap: () {
                  onPick(p);
                  Navigator.pop(ctx);
                },
              ),
            const SizedBox(height: 8),
          ]),
        );
      },
    );
  }

  Future<void> _pickTheme(BuildContext context, HubThemeChoice current, ValueChanged<HubThemeChoice> onPick) {
    return showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        const options = [
          (HubThemeChoice.system, 'Follow system', Icons.brightness_auto_rounded),
          (HubThemeChoice.light, 'Light', Icons.light_mode_rounded),
          (HubThemeChoice.dark, 'Dark', Icons.dark_mode_rounded),
        ];
        return SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SheetHeader(title: 'App theme'),
            for (final o in options)
              ListTile(
                leading: Icon(o.$3, color: o.$1 == current ? cs.primary : cs.onSurfaceVariant),
                title: Text(o.$2, style: TextStyle(fontWeight: FontWeight.w700, color: cs.onSurface)),
                trailing: o.$1 == current ? Icon(Icons.check_rounded, color: cs.primary) : null,
                onTap: () {
                  onPick(o.$1);
                  Navigator.pop(ctx);
                },
              ),
            const SizedBox(height: 8),
          ]),
        );
      },
    );
  }

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear browsing data?'),
        content: const Text('This removes your browser history and the list of finished downloads. Bookmarks are kept.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Clear')),
        ],
      ),
    );
    if (ok == true) {
      ref.read(historyProvider.notifier).clear();
      ref.read(downloadsProvider.notifier).clearCompleted();
      if (context.mounted) showHubSnack(context, 'Browsing data cleared', icon: Icons.cleaning_services_rounded);
    }
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(16)),
        child: Column(children: [
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: cs.onPrimaryContainer)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11.5, color: cs.onPrimaryContainer.withValues(alpha: 0.8))),
        ]),
      ),
    );
  }
}
