import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youpeak/features/media_hub/data/mock_media_data.dart';
import 'package:youpeak/features/media_hub/models/media_models.dart';
import 'package:youpeak/features/media_hub/providers/media_hub_providers.dart';
import 'package:youpeak/features/media_hub/screens/browser_screen.dart';
import 'package:youpeak/features/media_hub/widgets/hub_common.dart';
import 'package:youpeak/features/media_hub/widgets/platform_tiles.dart';

/// All sites, grouped by category, plus the person's own bookmarks.
class SitesDirectoryScreen extends ConsumerWidget {
  const SitesDirectoryScreen({super.key});

  Future<void> _addBookmark(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController();
    final url = TextEditingController();
    final accent = Theme.of(context).colorScheme.primary;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add bookmark'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, autofocus: true, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Name')),
          const SizedBox(height: 8),
          TextField(controller: url, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'URL', hintText: 'example.com')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (saved != true || url.text.trim().isEmpty) return;
    final uri = resolveAddress(url.text);
    ref.read(bookmarksProvider.notifier).add(
          SiteEntry(
            name: name.text.trim().isEmpty ? uri.host.replaceFirst('www.', '') : name.text.trim(),
            url: uri.toString(),
            category: SiteCategory.tools,
            color: accent,
          ),
        );
    if (context.mounted) showHubSnack(context, 'Bookmark added', icon: Icons.bookmark_added_rounded);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final bookmarks = ref.watch(bookmarksProvider);

    Widget grid(List<SiteEntry> sites, {bool removable = false}) => GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 4,
          mainAxisSpacing: 14,
          childAspectRatio: 0.82,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          children: [
            for (final s in sites)
              GestureDetector(
                onTap: () => pushHub(context, SearchAndBrowserScreen(initialInput: s.url)),
                onLongPress: removable
                    ? () {
                        ref.read(bookmarksProvider.notifier).remove(s);
                        showHubSnack(context, '${s.name} removed', icon: Icons.bookmark_remove_rounded);
                      }
                    : null,
                child: Column(children: [
                  SizedBox(width: 48, height: 48, child: SiteFace(color: s.color, icon: s.icon, name: s.name)),
                  const SizedBox(height: 6),
                  Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                ]),
              ),
          ],
        );

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('All sites')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addBookmark(context, ref),
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Bookmark'),
      ),
      body: ListView(padding: const EdgeInsets.only(bottom: 96), children: [
        for (final category in SiteCategory.values) ...[
          Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 12), child: Text(category.label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: cs.onSurface))),
          grid(MockMediaData.sites.where((s) => s.category == category).toList()),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 4),
          child: Row(children: [
            Expanded(child: Text('Your bookmarks', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: cs.onSurface))),
            if (bookmarks.isNotEmpty) Text('Long-press to remove', style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant)),
          ]),
        ),
        const SizedBox(height: 8),
        if (bookmarks.isEmpty)
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Text('Nothing here yet — tap “Add Bookmark”.', style: TextStyle(color: cs.onSurfaceVariant)))
        else
          grid(bookmarks, removable: true),
      ]),
    );
  }
}
