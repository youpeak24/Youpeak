import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youpeak/features/media_hub/models/media_models.dart';
import 'package:youpeak/features/media_hub/providers/media_hub_providers.dart';
import 'package:youpeak/features/media_hub/screens/browser_screen.dart';
import 'package:youpeak/features/media_hub/screens/library_screens.dart';
import 'package:youpeak/features/media_hub/screens/rewards_screen.dart';
import 'package:youpeak/features/media_hub/screens/sites_screen.dart';
import 'package:youpeak/features/media_hub/widgets/hub_common.dart';

/// Quick-tools sheet opened from the 2×2 grid icon in the header.
Future<void> showToolsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _ToolsSheet(hostContext: context),
  );
}

class _ToolsSheet extends ConsumerWidget {
  const _ToolsSheet({required this.hostContext});
  final BuildContext hostContext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final tab = ref.read(hubTabProvider.notifier);
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);

    void run(VoidCallback action) {
      Navigator.of(context).pop();
      if (hostContext.mounted) action();
    }

    Future<void> pasteLink() async {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text?.trim() ?? '';
      if (!hostContext.mounted) return;
      if (text.isEmpty) {
        showHubSnack(hostContext, 'Clipboard is empty — copy a link first', icon: Icons.content_paste_off_rounded);
        return;
      }
      pushHub(hostContext, SearchAndBrowserScreen(initialInput: text));
    }

    final tools = <_Tool>[
      _Tool('Paste link', Icons.content_paste_go_rounded, () => run(pasteLink)),
      _Tool('Sites', Icons.apps_rounded, () => run(() => pushHub(hostContext, const SitesDirectoryScreen()))),
      _Tool('Bookmarks', Icons.bookmark_rounded, () => run(() => pushHub(hostContext, const BookmarksScreen()))),
      _Tool('History', Icons.history_rounded, () => run(() => pushHub(hostContext, const BrowserHistoryScreen()))),
      _Tool('Downloads', Icons.download_done_rounded, () => run(() => tab.select(2))),
      _Tool('Rewards', Icons.card_giftcard_rounded, () => run(() => pushHub(hostContext, const RewardsScreen()))),
      _Tool('Wi-Fi only', settings.wifiOnly ? Icons.wifi_rounded : Icons.network_cell_rounded, () => settingsNotifier.update((s) => s.copyWith(wifiOnly: !s.wifiOnly)), active: settings.wifiOnly),
      _Tool('Dark mode', Icons.dark_mode_rounded, () {
        final dark = Theme.of(context).brightness == Brightness.dark;
        settingsNotifier.update((s) => s.copyWith(theme: dark ? HubThemeChoice.light : HubThemeChoice.dark));
      }, active: Theme.of(context).brightness == Brightness.dark),
    ];

    return SafeArea(
      top: false,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SheetHeader(title: 'Quick tools', subtitle: 'Shortcuts for browsing and downloading'),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 4,
            mainAxisSpacing: 14,
            childAspectRatio: 0.86,
            children: [
              for (final t in tools)
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: t.onTap,
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(color: t.active ? cs.primary : cs.primaryContainer, borderRadius: BorderRadius.circular(16)),
                      child: Icon(t.icon, color: t.active ? cs.onPrimary : cs.onPrimaryContainer),
                    ),
                    const SizedBox(height: 6),
                    Text(t.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: cs.onSurface)),
                  ]),
                ),
            ],
          ),
        ),
      ]),
    );
  }
}

class _Tool {
  const _Tool(this.label, this.icon, this.onTap, {this.active = false});
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool active;
}
