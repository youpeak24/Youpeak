import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youpeak/features/media_hub/providers/media_hub_providers.dart';
import 'package:youpeak/features/media_hub/screens/browser_screen.dart';
import 'package:youpeak/features/media_hub/widgets/hub_common.dart';
import 'package:youpeak/features/media_hub/widgets/platform_tiles.dart';

class BookmarksScreen extends ConsumerWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final bookmarks = ref.watch(bookmarksProvider);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Bookmarks')),
      body: bookmarks.isEmpty
          ? const HubEmpty(icon: Icons.bookmark_border_rounded, title: 'No bookmarks yet', message: 'Tap the bookmark icon in the browser to save a page.')
          : ListView.builder(
              itemCount: bookmarks.length,
              itemBuilder: (context, i) {
                final b = bookmarks[i];
                return Dismissible(
                  key: ValueKey(b.url),
                  direction: DismissDirection.endToStart,
                  background: Container(color: cs.error, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), child: Icon(Icons.delete_rounded, color: cs.onError)),
                  onDismissed: (_) {
                    ref.read(bookmarksProvider.notifier).remove(b);
                    showHubSnack(context, '${b.name} removed', icon: Icons.bookmark_remove_rounded, actionLabel: 'UNDO', onAction: () => ref.read(bookmarksProvider.notifier).add(b));
                  },
                  child: ListTile(
                    leading: SizedBox(width: 40, height: 40, child: SiteFace(color: b.color, icon: b.icon, name: b.name)),
                    title: Text(b.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, color: cs.onSurface)),
                    subtitle: Text(b.url, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                    onTap: () => pushHub(context, SearchAndBrowserScreen(initialInput: b.url)),
                  ),
                );
              },
            ),
    );
  }
}

class BrowserHistoryScreen extends ConsumerWidget {
  const BrowserHistoryScreen({super.key});

  String _when(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'Just now';
    if (d.inHours < 1) return '${d.inMinutes}m ago';
    if (d.inDays < 1) return '${d.inHours}h ago';
    return '${d.inDays}d ago';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final history = ref.watch(historyProvider);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Browser history'),
        actions: [
          if (history.isNotEmpty)
            TextButton(
              onPressed: () {
                ref.read(historyProvider.notifier).clear();
                showHubSnack(context, 'History cleared', icon: Icons.delete_sweep_rounded);
              },
              child: const Text('Clear all'),
            ),
        ],
      ),
      body: history.isEmpty
          ? const HubEmpty(icon: Icons.history_rounded, title: 'No history', message: 'Pages you open in the in-app browser show up here.')
          : ListView.builder(
              itemCount: history.length,
              itemBuilder: (context, i) {
                final h = history[i];
                return ListTile(
                  leading: Icon(Icons.history_rounded, color: cs.onSurfaceVariant),
                  title: Text(h.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, color: cs.onSurface)),
                  subtitle: Text('${h.url}\n${_when(h.visitedAt)}', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                  isThreeLine: true,
                  trailing: IconButton(tooltip: 'Remove', icon: const Icon(Icons.close_rounded), onPressed: () => ref.read(historyProvider.notifier).remove(h)),
                  onTap: () => pushHub(context, SearchAndBrowserScreen(initialInput: h.url)),
                );
              },
            ),
    );
  }
}
