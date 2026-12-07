import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youpeak/core/theme/theme_view.dart';
import 'package:youpeak/features/media_hub/models/media_models.dart';
import 'package:youpeak/features/media_hub/providers/media_hub_providers.dart';
import 'package:youpeak/features/media_hub/screens/home_dashboard.dart';
import 'package:youpeak/features/media_hub/screens/music_screen.dart';
import 'package:youpeak/features/media_hub/screens/my_files_screen.dart';
import 'package:youpeak/features/media_hub/screens/profile_screen.dart';
import 'package:youpeak/features/media_hub/widgets/hub_common.dart';
import 'package:youpeak/features/media_hub/widgets/mini_player.dart';

/// Root of the Youpeak media hub: Home · Music · My Files · Me.
///
/// Needs a Riverpod `ProviderScope` above it (the app already provides one).
/// Open it from anywhere with `Navigator.of(context).push(MediaHubShell.route())`.
class MediaHubShell extends ConsumerWidget {
  const MediaHubShell({super.key});

  static Route<void> route() => MaterialPageRoute<void>(settings: const RouteSettings(name: hubShellRouteName), builder: (_) => const MediaHubShell());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(hubTabProvider);
    final choice = ref.watch(settingsProvider.select((s) => s.theme));

    // "System" keeps the surrounding app's theme; Light / Dark force the app's
    // own palettes (Themes.light / Themes.dark) inside the hub only.
    final theme = switch (choice) {
      HubThemeChoice.system => Theme.of(context),
      HubThemeChoice.light => Themes.light,
      HubThemeChoice.dark => Themes.dark,
    };

    // Tell the person when a download finishes.
    ref.listen<List<DownloadTask>>(downloadsProvider, (prev, next) {
      final before = {for (final t in prev ?? const <DownloadTask>[]) t.id: t.isDone};
      for (final t in next) {
        if (t.isDone && before[t.id] == false) {
          showHubSnack(context, 'Saved: ${t.item.title}', icon: Icons.download_done_rounded, actionLabel: 'OPEN', onAction: () => ref.read(hubTabProvider.notifier).select(t.isAudio ? 1 : 2));
          break;
        }
      }
    });

    return Theme(
      data: theme,
      child: Builder(builder: (context) {
        return PopScope(
          canPop: tab == 0,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) ref.read(hubTabProvider.notifier).select(0);
          },
          child: Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            body: IndexedStack(index: tab, children: const [HomeDashboard(), MusicScreen(), MyFilesScreen(), ProfileScreen()]),
            bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
              const MiniPlayer(),
              _HubNavBar(index: tab, onSelect: ref.read(hubTabProvider.notifier).select),
            ]),
          ),
        );
      }),
    );
  }
}

class _HubNavBar extends ConsumerWidget {
  const _HubNavBar({required this.index, required this.onSelect});
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final active = ref.watch(activeDownloadCountProvider);

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6))),
        boxShadow: [BoxShadow(color: Theme.of(context).shadowColor.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, -2))],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(children: [
            _NavItem(label: 'HOME', icon: Icons.home_outlined, activeIcon: Icons.home_filled, selected: index == 0, onTap: () => onSelect(0)),
            _NavItem(label: 'MUSIC', icon: Icons.music_note_outlined, activeIcon: Icons.music_note, selected: index == 1, onTap: () => onSelect(1)),
            _NavItem(label: 'MY FILES', icon: Icons.download_outlined, activeIcon: Icons.download, selected: index == 2, badge: active, onTap: () => onSelect(2)),
            _NavItem(label: 'ME', icon: Icons.person_outline, activeIcon: Icons.person, selected: index == 3, onTap: () => onSelect(3)),
          ]),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.label, required this.icon, required this.activeIcon, required this.selected, required this.onTap, this.badge = 0});
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = selected ? cs.primary : cs.onSurfaceVariant;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: onTap,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Stack(clipBehavior: Clip.none, children: [
              Icon(selected ? activeIcon : icon, color: color, size: 26),
              if (badge > 0)
                Positioned(
                  right: -8,
                  top: -4,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 16),
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(8), border: Border.all(color: cs.surface, width: 1.2)),
                    child: Text('$badge', textAlign: TextAlign.center, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: cs.onPrimary, height: 1.2)),
                  ),
                ),
            ]),
            const SizedBox(height: 3),
            Text(label, style: TextStyle(fontSize: 10, fontWeight: selected ? FontWeight.w800 : FontWeight.w600, letterSpacing: 0.3, color: color)),
          ]),
        ),
      ),
    );
  }
}
