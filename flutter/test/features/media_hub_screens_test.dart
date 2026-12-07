import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:youpeak/core/theme/app_color.dart';
import 'package:youpeak/features/media_hub/data/mock_media_data.dart';
import 'package:youpeak/features/media_hub/providers/media_hub_providers.dart';
import 'package:youpeak/features/media_hub/screens/browser_screen.dart';
import 'package:youpeak/features/media_hub/screens/media_hub_shell.dart';
import 'package:youpeak/features/media_hub/screens/rewards_screen.dart';
import 'package:youpeak/features/media_hub/screens/shorts_screen.dart';
import 'package:youpeak/features/media_hub/screens/sites_screen.dart';
import 'package:youpeak/features/media_hub/screens/video_player_screen.dart';

/// App palette without the Google Fonts network fetch `Themes` triggers.
ThemeData _theme() => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: AppColor.primaryColor).copyWith(primary: AppColor.primaryColor),
    );

Future<ProviderContainer> _pump(WidgetTester tester, Widget screen) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(420, 900);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final container = ProviderContainer();
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: MaterialApp(theme: _theme(), home: screen)),
  );
  await tester.pump();
  return container;
}

void main() {
  testWidgets('browser: suggestions, go, fallback page, bookmark, tabs, download FAB', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows; // no WebView here
    try {
      final container = await _pump(tester, const SearchAndBrowserScreen(autofocus: true));
      await tester.pump();
      expect(find.text('TRENDING SEARCHES'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'anirudh');
      await tester.pump();
      expect(find.text('Search "anirudh"'), findsOneWidget);

      await tester.tap(find.text('anirudh hits'));
      await tester.pump();
      expect(find.text('In-app browser needs a phone'), findsOneWidget);

      // No media on this page -> an honest message, not a fake download.
      await tester.tap(find.bySemanticsLabel(RegExp('Download')));
      await tester.pump();
      expect(find.textContaining('No downloadable media'), findsOneWidget);

      final before = container.read(bookmarksProvider).length;
      await tester.tap(find.byTooltip('Add bookmark'));
      await tester.pump();
      expect(container.read(bookmarksProvider).length, before + 1);

      await tester.tap(find.byTooltip('Tabs'));
      await tester.pumpAndSettle();
      expect(find.text('1 tab'), findsOneWidget);
      await tester.tap(find.text('New tab'));
      await tester.pumpAndSettle();
      expect(find.text('2'), findsOneWidget);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('player: details render without network and open the download sheet', (tester) async {
    await _pump(tester, VideoPlayerScreen(item: MockMediaData.feed.first));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Related videos'), findsOneWidget);
    expect(find.text('Background play'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Download'));
    // Not pumpAndSettle: the loading spinner animates while the video plugin
    // is unavailable in tests.
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('1080p Full HD'), findsOneWidget);
  });

  testWidgets('shorts: pager shows channel and download opens the sheet', (tester) async {
    await _pump(tester, const ShortsPlayerScreen());
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text(MockMediaData.shorts.first.channel), findsOneWidget);
    await tester.tap(find.byTooltip('Download'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('720p HD'), findsOneWidget);
  });

  testWidgets('rewards: spin awards points', (tester) async {
    final container = await _pump(tester, const RewardsScreen());
    final before = container.read(rewardPointsProvider);
    await tester.scrollUntilVisible(find.textContaining('left'), 200);
    await tester.tap(find.textContaining('left'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    expect(container.read(rewardPointsProvider), greaterThan(before));
  });

  testWidgets('sites: add bookmark', (tester) async {
    final container = await _pump(tester, const SitesDirectoryScreen());
    expect(find.text('Social'), findsOneWidget);
    await tester.tap(find.text('Add Bookmark'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'My site');
    await tester.enterText(find.widgetWithText(TextField, 'URL'), 'example.com');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(container.read(bookmarksProvider).any((b) => b.name == 'My site' && b.url == 'https://example.com'), isTrue);
  });

  testWidgets('vault: create PIN, unlock, lock', (tester) async {
    final container = await _pump(tester, const MediaHubShell());
    await tester.tap(find.text('MY FILES'));
    await tester.pump();
    await tester.ensureVisible(find.text('Private Vault')); // tab bar scrolls under the test font
    await tester.tap(find.text('Private Vault'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create PIN'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '1234');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '1234');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(container.read(vaultUnlockedProvider), isTrue);
    expect(find.text('Vault unlocked'), findsOneWidget);
    await tester.tap(find.text('Lock'));
    await tester.pump();
    expect(container.read(vaultUnlockedProvider), isFalse);
  });

  testWidgets('tools sheet opens and Downloads jumps to My Files', (tester) async {
    final container = await _pump(tester, const MediaHubShell());
    await tester.tap(find.byTooltip('Quick tools'));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    for (final t in ['Paste link', 'Sites', 'Bookmarks', 'History', 'Rewards']) {
      expect(find.descendant(of: sheet, matching: find.text(t)), findsOneWidget, reason: t);
    }
    await tester.tap(find.descendant(of: sheet, matching: find.text('Downloads')));
    await tester.pumpAndSettle();
    expect(container.read(hubTabProvider), 2);
  });

  testWidgets('profile: settings controls update state', (tester) async {
    final container = await _pump(tester, const MediaHubShell());
    await tester.tap(find.text('ME'));
    await tester.pump();
    await tester.tap(find.byType(Switch).first);
    await tester.pump();
    expect(container.read(settingsProvider).wifiOnly, isTrue);
    await tester.tap(find.text('5'));
    await tester.pump();
    expect(container.read(settingsProvider).maxConcurrent, 5);
  });
}
