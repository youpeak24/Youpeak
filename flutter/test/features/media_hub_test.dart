import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:youpeak/core/theme/app_color.dart';
import 'package:youpeak/features/media_hub/data/mock_media_data.dart';
import 'package:youpeak/features/media_hub/models/media_models.dart';
import 'package:youpeak/features/media_hub/providers/media_hub_providers.dart';
import 'package:youpeak/features/media_hub/screens/media_hub_shell.dart';
import 'package:youpeak/features/media_hub/widgets/hub_common.dart';

/// App palette without the Google Fonts network fetch `Themes` triggers.
ThemeData _theme() => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: AppColor.primaryColor).copyWith(primary: AppColor.primaryColor),
    );

Future<ProviderContainer> _pump(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(420, 900);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final container = ProviderContainer();
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(theme: _theme(), home: const MediaHubShell()),
    ),
  );
  await tester.pump();
  return container;
}

void main() {
  group('Home dashboard', () {
    testWidgets('shows search pill, chips, platform row and feed', (tester) async {
      await _pump(tester);
      expect(find.text('Search or enter url'), findsOneWidget);
      // The chip row scrolls horizontally, so only the first few are built.
      for (final label in ['Shorts', 'All', 'Music']) {
        expect(find.text(label), findsWidgets, reason: label);
      }
      for (final label in ['Youtube', 'Instagram', 'Facebook', 'Google', 'Sites']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('HOME'), findsOneWidget);
      expect(find.text('MY FILES'), findsOneWidget);
      expect(find.textContaining('Luna Bunny'), findsOneWidget);
    });

    testWidgets('category chip filters the feed', (tester) async {
      final container = await _pump(tester);
      // Chips scroll horizontally; the first Scrollable is the chip row.
      await tester.scrollUntilVisible(find.text('Gaming'), 120, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Gaming'));
      await tester.pump();
      expect(container.read(categoryProvider), MediaCategory.gaming);
      final feed = container.read(feedProvider);
      expect(feed, isNotEmpty);
      expect(feed.every((v) => v.category == MediaCategory.gaming), isTrue);
    });

    testWidgets('plus button adds to Watch Later', (tester) async {
      final container = await _pump(tester);
      await tester.tap(find.bySemanticsLabel('Add to Watch Later').first);
      await tester.pump();
      expect(container.read(playlistsProvider)[PlaylistsNotifier.watchLater], isNotEmpty);
    });
  });

  group('Download flow', () {
    testWidgets('quality sheet → queue → completes in My Files', (tester) async {
      final container = await _pump(tester);

      await tester.tap(find.byTooltip('Download').first);
      await tester.pumpAndSettle();
      expect(find.text('720p HD'), findsOneWidget);
      expect(find.text('1080p Full HD'), findsOneWidget);

      await tester.tap(find.text('Audio'));
      await tester.pumpAndSettle();
      expect(find.text('MP3 · 128 kbps'), findsOneWidget);
      expect(find.text('MP3 · 320 kbps'), findsOneWidget);

      await tester.tap(find.byType(FilledButton).last);
      await tester.pumpAndSettle();
      final tasks = container.read(downloadsProvider);
      expect(tasks, hasLength(1));
      expect(tasks.first.isAudio, isTrue);

      // Badge on the MY FILES tab while a download is active.
      expect(find.text('1'), findsWidgets);

      await tester.tap(find.text('MY FILES'));
      await tester.pump();
      for (var i = 0; i < 60 && !container.read(downloadsProvider).first.isDone; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(container.read(downloadsProvider).first.isDone, isTrue);
      expect(container.read(activeDownloadCountProvider), 0);
      // One more tick: the notifier cancels its timer once nothing is active.
      await tester.pump(const Duration(milliseconds: 400));
    });

    testWidgets('bottom navigation reaches every tab', (tester) async {
      final container = await _pump(tester);
      for (final entry in {'MUSIC': 1, 'MY FILES': 2, 'ME': 3, 'HOME': 0}.entries) {
        await tester.tap(find.text(entry.key));
        await tester.pump();
        expect(container.read(hubTabProvider), entry.value, reason: entry.key);
      }
    });
  });

  group('Downloads provider', () {
    final item = MockMediaData.feed.first;
    final format = DownloadFormat.forItem(item).first;

    test('respects the max-concurrent setting', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(settingsProvider.notifier).update((s) => s.copyWith(maxConcurrent: 1));
      final notifier = container.read(downloadsProvider.notifier);
      notifier
        ..start(item, format)
        ..start(item, format);
      await Future<void>.delayed(const Duration(milliseconds: 700));
      final tasks = container.read(downloadsProvider);
      expect(tasks.where((t) => t.status == DownloadStatus.downloading || t.isDone), hasLength(1));
      expect(tasks.where((t) => t.status == DownloadStatus.queued), hasLength(1));
    });

    test('pause stops progress and resume continues', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(downloadsProvider.notifier);
      final task = notifier.start(item, DownloadFormat.forItem(item).last);
      await Future<void>.delayed(const Duration(milliseconds: 700));
      notifier.pause(task.id);
      final at = container.read(downloadsProvider).first.progress;
      await Future<void>.delayed(const Duration(milliseconds: 700));
      expect(container.read(downloadsProvider).first.progress, at);
      notifier.resume(task.id);
      await Future<void>.delayed(const Duration(milliseconds: 700));
      expect(container.read(downloadsProvider).first.progress, greaterThan(at));
    });
  });

  test('address resolution: URL, bare domain, search phrase', () {
    expect(resolveAddress('https://m.youtube.com/watch?v=1').host, 'm.youtube.com');
    expect(resolveAddress('instagram.com/reel/abc').toString(), 'https://instagram.com/reel/abc');
    final search = resolveAddress('tamil songs 2026');
    expect(search.host, 'www.google.com');
    expect(search.queryParameters['q'], 'tamil songs 2026');
  });

  test('download sizes scale with duration and quality', () {
    final short = DownloadFormat.forItem(MockMediaData.feed.firstWhere((v) => v.duration == '3:27'));
    final long = DownloadFormat.forItem(MockMediaData.feed.firstWhere((v) => v.duration == '48:12'));
    double mb(List<DownloadFormat> f, String id) => f.firstWhere((x) => x.id == id).sizeMb;
    expect(mb(long, 'v720'), greaterThan(mb(short, 'v720')));
    expect(mb(short, 'v1080'), greaterThan(mb(short, 'v720')));
    expect(mb(short, 'mp3_320'), greaterThan(mb(short, 'mp3_128')));
  });
}
