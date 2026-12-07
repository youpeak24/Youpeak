import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youpeak/features/media_hub/models/media_models.dart';
import 'package:youpeak/features/media_hub/providers/media_hub_providers.dart';
import 'package:youpeak/features/media_hub/widgets/hub_common.dart';

/// Opens the format & quality picker for [item]. Reused by the feed cards, the
/// player screen, Shorts and the browser's download button.
Future<void> showDownloadSheet(BuildContext context, VideoItem item, {FormatKind initialKind = FormatKind.video}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => DownloadBottomSheet(item: item, hostContext: context, initialKind: initialKind),
  );
}

class DownloadBottomSheet extends ConsumerStatefulWidget {
  const DownloadBottomSheet({super.key, required this.item, required this.hostContext, this.initialKind = FormatKind.video});

  final VideoItem item;

  /// Context of the screen that opened the sheet; it outlives the sheet, so the
  /// confirmation snackbar and "View" action are shown from it.
  final BuildContext hostContext;
  final FormatKind initialKind;

  @override
  ConsumerState<DownloadBottomSheet> createState() => _DownloadBottomSheetState();
}

class _DownloadBottomSheetState extends ConsumerState<DownloadBottomSheet> {
  late FormatKind _kind = widget.initialKind;
  late final List<DownloadFormat> _formats = DownloadFormat.forItem(widget.item);
  late DownloadFormat _selected = _defaultFor(_kind);

  DownloadFormat _defaultFor(FormatKind kind) => kind == FormatKind.video ? _formats.firstWhere((f) => f.id == 'v720') : _formats.firstWhere((f) => f.id == 'mp3_128');

  void _setKind(FormatKind kind) {
    if (kind == _kind) return;
    setState(() {
      _kind = kind;
      _selected = _defaultFor(kind);
    });
  }

  void _download() {
    final host = widget.hostContext;
    final tab = ref.read(hubTabProvider.notifier);
    final already = ref.read(downloadsProvider.notifier).isDownloaded(widget.item, _selected);
    ref.read(downloadsProvider.notifier).start(widget.item, _selected);
    Navigator.of(context).pop();
    if (host.mounted) {
      showHubSnack(
        host,
        already ? 'Added again: ${_selected.label}' : 'Download started · ${_selected.label}',
        icon: Icons.download_rounded,
        actionLabel: 'VIEW',
        onAction: () {
          tab.select(2);
          if (host.mounted) popToHubShell(host);
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final path = ref.watch(settingsProvider.select((s) => s.downloadPath));
    final options = _formats.where((f) => f.kind == _kind).toList();

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SheetHeader(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(width: 96, height: 54, child: HubImage(widget.item.thumbnail)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.item.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: cs.onSurface, height: 1.25)),
                  const SizedBox(height: 4),
                  Text('${widget.item.channel} • ${widget.item.duration}', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: cs.surfaceContainer, borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                _KindTab(label: 'Video', icon: Icons.videocam_rounded, selected: _kind == FormatKind.video, onTap: () => _setKind(FormatKind.video)),
                _KindTab(label: 'Audio', icon: Icons.headphones_rounded, selected: _kind == FormatKind.audio, onTap: () => _setKind(FormatKind.audio)),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          for (final f in options)
            _FormatTile(
              format: f,
              selected: f.id == _selected.id,
              onTap: () => setState(() => _selected = f),
            ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              Icon(Icons.folder_outlined, size: 16, color: cs.onSurfaceVariant),
              const SizedBox(width: 6),
              Expanded(child: Text('Saves to $path', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant))),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                onPressed: _download,
                icon: const Icon(Icons.download_rounded),
                label: Text('Download  ·  ${_selected.sizeLabel}'),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _KindTab extends StatelessWidget {
  const _KindTab({required this.label, required this.icon, required this.selected, required this.onTap});
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(color: selected ? cs.primary : Colors.transparent, borderRadius: BorderRadius.circular(11)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 18, color: selected ? cs.onPrimary : cs.onSurfaceVariant),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: selected ? cs.onPrimary : cs.onSurfaceVariant)),
          ]),
        ),
      ),
    );
  }
}

class _FormatTile extends StatelessWidget {
  const _FormatTile({required this.format, required this.selected, required this.onTap});
  final DownloadFormat format;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: selected ? cs.primaryContainer : cs.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? cs.primary : cs.outlineVariant, width: selected ? 1.6 : 1),
          ),
          child: Row(children: [
            Icon(selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, size: 22, color: selected ? cs.primary : cs.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(
              child: Row(children: [
                Flexible(child: Text(format.label, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: cs.onSurface))),
                if (format.badge != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(6)),
                    child: Text(format.badge!, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: cs.onPrimary)),
                  ),
                ],
              ]),
            ),
            Text(format.sizeLabel, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: cs.onSurfaceVariant)),
          ]),
        ),
      ),
    );
  }
}
