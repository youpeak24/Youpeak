import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youpeak/features/media_hub/models/media_models.dart';
import 'package:youpeak/features/media_hub/providers/media_hub_providers.dart';
import 'package:youpeak/features/media_hub/screens/video_player_screen.dart';
import 'package:youpeak/features/media_hub/widgets/hub_common.dart';

/// Download manager and file browser.
class MyFilesScreen extends ConsumerWidget {
  const MyFilesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final tasks = ref.watch(downloadsProvider);
    final active = tasks.where((t) => !t.isDone).length;

    return DefaultTabController(
      length: 4,
      child: Material(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          bottom: false,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 4),
              child: Row(children: [
                Expanded(child: Text('My Files', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: cs.onSurface))),
                if (tasks.any((t) => t.isDone))
                  TextButton.icon(
                    onPressed: () {
                      ref.read(downloadsProvider.notifier).clearCompleted();
                      showHubSnack(context, 'Cleared completed files from the list', icon: Icons.cleaning_services_rounded);
                    },
                    icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                    label: const Text('Clear done'),
                  ),
              ]),
            ),
            TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: cs.primary,
              unselectedLabelColor: cs.onSurfaceVariant,
              indicatorColor: cs.primary,
              dividerColor: cs.outlineVariant,
              labelPadding: const EdgeInsets.symmetric(horizontal: 12),
              labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
              tabs: [
                Tab(child: Row(children: [
                  const Text('Downloading'),
                  if (active > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(8)),
                      child: Text('$active', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: cs.onPrimary)),
                    ),
                  ],
                ])),
                const Tab(text: 'Videos'),
                const Tab(text: 'Music'),
                const Tab(text: 'Private Vault'),
              ],
            ),
            const Expanded(
              child: TabBarView(children: [_DownloadingTab(), _CompletedTab(audio: false), _CompletedTab(audio: true), _VaultTab()]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _DownloadingTab extends ConsumerWidget {
  const _DownloadingTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(downloadsProvider).where((t) => !t.isDone).toList();
    final notifier = ref.read(downloadsProvider.notifier);
    final cs = Theme.of(context).colorScheme;
    if (tasks.isEmpty) {
      return HubEmpty(
        icon: Icons.download_for_offline_outlined,
        title: 'No active downloads',
        message: 'Tap the download icon on any video, or use the browser to grab media.',
        action: FilledButton(onPressed: () => ref.read(hubTabProvider.notifier).select(0), child: const Text('Browse videos')),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: tasks.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final t = tasks[i];
        final paused = t.status == DownloadStatus.paused;
        final queued = t.status == DownloadStatus.queued;
        final status = paused ? 'Paused' : (queued ? (notifier.waitingForWifi ? 'Waiting for Wi-Fi…' : 'Waiting…') : '${(t.format.sizeMb * t.progress).toStringAsFixed(1)} / ${t.format.sizeLabel}');
        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: cs.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: cs.outlineVariant), boxShadow: softShadow(context)),
          child: Row(children: [
            _Thumb(item: t.item, audio: t.isAudio),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t.item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: cs.onSurface)),
                const SizedBox(height: 2),
                Text(t.format.label, style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant)),
                const SizedBox(height: 8),
                ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: queued ? null : t.progress, minHeight: 5, color: cs.primary, backgroundColor: cs.primaryContainer)),
                const SizedBox(height: 5),
                Row(children: [
                  Flexible(child: Text(status, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant))),
                  const SizedBox(width: 8),
                  const Spacer(),
                  Text('${(t.progress * 100).round()}%', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: cs.primary)),
                ]),
              ]),
            ),
            IconButton(
              tooltip: paused ? 'Resume' : 'Pause',
              icon: Icon(paused ? Icons.play_circle_fill_rounded : Icons.pause_circle_filled_rounded, color: cs.primary, size: 30),
              onPressed: () => paused ? notifier.resume(t.id) : notifier.pause(t.id),
            ),
            IconButton(
              tooltip: 'Cancel',
              icon: Icon(Icons.close_rounded, color: cs.onSurfaceVariant),
              onPressed: () {
                notifier.cancel(t.id);
                showHubSnack(context, 'Download cancelled', icon: Icons.cancel_outlined);
              },
            ),
          ]),
        );
      },
    );
  }
}

class _CompletedTab extends ConsumerWidget {
  const _CompletedTab({required this.audio});
  final bool audio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(downloadsProvider).where((t) => t.isDone && !t.inVault && t.isAudio == audio).toList();
    if (tasks.isEmpty) {
      return HubEmpty(
        icon: audio ? Icons.library_music_outlined : Icons.video_library_outlined,
        title: audio ? 'No music yet' : 'No videos yet',
        message: audio ? 'Download audio (MP3 / M4A) and it will show up here.' : 'Finished video downloads will show up here.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: tasks.length,
      itemBuilder: (context, i) => _FileTile(task: tasks[i]),
    );
  }
}

class _FileTile extends ConsumerWidget {
  const _FileTile({required this.task});
  final DownloadTask task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final notifier = ref.read(downloadsProvider.notifier);

    void open() {
      if (task.isAudio) {
        ref.read(nowPlayingProvider.notifier).play(task.item);
      } else {
        pushHub(context, VideoPlayerScreen(item: task.item));
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: open,
        child: Row(children: [
          _Thumb(item: task.item, audio: task.isAudio),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(task.item.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, height: 1.25, color: cs.onSurface)),
              const SizedBox(height: 3),
              Text('${task.format.label} • ${task.format.sizeLabel}', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            ]),
          ),
          PopupMenuButton<String>(
            tooltip: 'More',
            icon: Icon(Icons.more_vert, color: cs.onSurfaceVariant),
            onSelected: (v) {
              switch (v) {
                case 'play':
                  open();
                case 'vault':
                  notifier.moveToVault(task.id, true);
                  showHubSnack(context, 'Moved to Private Vault', icon: Icons.lock_rounded);
                case 'delete':
                  notifier.cancel(task.id);
                  showHubSnack(context, 'File deleted', icon: Icons.delete_outline_rounded);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'play', child: Text(task.isAudio ? 'Play audio' : 'Play video')),
              const PopupMenuItem(value: 'vault', child: Text('Move to Private Vault')),
              const PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ]),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.item, required this.audio});
  final VideoItem item;
  final bool audio;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 88,
          height: 56,
          child: Stack(fit: StackFit.expand, children: [
            HubImage(item.thumbnail),
            if (audio) Container(color: Colors.black38, child: const Icon(Icons.music_note_rounded, color: Colors.white, size: 24)),
          ]),
        ),
      );
}

// ─── Private vault ────────────────────────────────────────────────────────────

Future<String?> _askPin(BuildContext context, {required String title, String? message}) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (message != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(message)),
        TextField(
          controller: controller,
          autofocus: true,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 4,
          textAlign: TextAlign.center,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: const TextStyle(fontSize: 24, letterSpacing: 12, fontWeight: FontWeight.w800),
          decoration: const InputDecoration(counterText: '', hintText: '••••'),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('OK')),
      ],
    ),
  );
}

class _VaultTab extends ConsumerWidget {
  const _VaultTab();

  Future<void> _unlock(BuildContext context, WidgetRef ref) async {
    final pin = ref.read(vaultPinProvider);
    if (pin == null) {
      final first = await _askPin(context, title: 'Create vault PIN', message: 'Choose a 4-digit PIN to lock your private files.');
      if (first == null || first.length != 4 || !context.mounted) {
        if (first != null && context.mounted) showHubSnack(context, 'PIN must be 4 digits', icon: Icons.error_outline_rounded);
        return;
      }
      final again = await _askPin(context, title: 'Confirm PIN');
      if (!context.mounted) return;
      if (again != first) {
        showHubSnack(context, "PINs didn't match", icon: Icons.error_outline_rounded);
        return;
      }
      ref.read(vaultPinProvider.notifier).setPin(first);
      ref.read(vaultUnlockedProvider.notifier).set(true);
    } else {
      final entered = await _askPin(context, title: 'Enter vault PIN');
      if (entered == null || !context.mounted) return;
      if (entered == pin) {
        ref.read(vaultUnlockedProvider.notifier).set(true);
      } else {
        showHubSnack(context, 'Wrong PIN', icon: Icons.error_outline_rounded);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final unlocked = ref.watch(vaultUnlockedProvider);
    final hasPin = ref.watch(vaultPinProvider) != null;

    if (!unlocked) {
      return HubEmpty(
        icon: Icons.lock_rounded,
        title: 'Private Vault',
        message: hasPin ? 'Enter your PIN to see your private files.' : 'Hide downloads behind a PIN. Move any file here from its ⋮ menu.',
        action: FilledButton.icon(onPressed: () => _unlock(context, ref), icon: Icon(hasPin ? Icons.lock_open_rounded : Icons.pin_rounded), label: Text(hasPin ? 'Unlock' : 'Create PIN')),
      );
    }

    final tasks = ref.watch(downloadsProvider).where((t) => t.isDone && t.inVault).toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 0),
        child: Row(children: [
          Icon(Icons.lock_open_rounded, color: cs.primary, size: 18),
          const SizedBox(width: 8),
          Text('Vault unlocked', style: TextStyle(fontWeight: FontWeight.w700, color: cs.onSurface)),
          const Spacer(),
          TextButton(onPressed: () => ref.read(vaultUnlockedProvider.notifier).set(false), child: const Text('Lock')),
        ]),
      ),
      Expanded(
        child: tasks.isEmpty
            ? const HubEmpty(icon: Icons.enhanced_encryption_outlined, title: 'Vault is empty', message: 'Use “Move to Private Vault” on a finished download.')
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                itemCount: tasks.length,
                itemBuilder: (context, i) {
                  final t = tasks[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(children: [
                      _Thumb(item: t.item, audio: t.isAudio),
                      const SizedBox(width: 12),
                      Expanded(child: Text(t.item.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: cs.onSurface))),
                      IconButton(
                        tooltip: 'Remove from vault',
                        icon: Icon(Icons.lock_open_rounded, color: cs.primary),
                        onPressed: () {
                          ref.read(downloadsProvider.notifier).moveToVault(t.id, false);
                          showHubSnack(context, 'Moved out of the vault', icon: Icons.lock_open_rounded);
                        },
                      ),
                      IconButton(
                        tooltip: 'Delete',
                        icon: Icon(Icons.delete_outline_rounded, color: cs.onSurfaceVariant),
                        onPressed: () => ref.read(downloadsProvider.notifier).cancel(t.id),
                      ),
                    ]),
                  );
                },
              ),
      ),
    ]);
  }
}
