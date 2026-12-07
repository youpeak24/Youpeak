import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:youpeak/core/theme/app_color.dart';
import 'package:youpeak/features/media_hub/models/media_models.dart';
import 'package:youpeak/features/media_hub/data/mock_media_data.dart';
import 'package:youpeak/features/media_hub/providers/media_hub_providers.dart';
import 'package:youpeak/features/media_hub/screens/media_hub_shell.dart';
import 'package:youpeak/features/media_hub/screens/video_player_screen.dart';

/// Loads the SDK's Roboto so text has realistic widths (the default test font,
/// Ahem, is 1em per character and reports overflows that never happen).
Future<void> _loadRoboto() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final dir = '$root/bin/cache/artifacts/material_fonts';
  final loader = FontLoader('Roboto');
  var any = false;
  for (final f in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']) {
    final file = File('$dir/$f');
    if (file.existsSync()) {
      loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
      any = true;
    }
  }
  if (any) await loader.load();
}

ThemeData _theme(Brightness b) => ThemeData(
      useMaterial3: true,
      fontFamily: 'Roboto',
      colorScheme: ColorScheme.fromSeed(seedColor: AppColor.primaryColor, brightness: b).copyWith(primary: b == Brightness.dark ? AppColor.brightGreen : AppColor.primaryColor),
    );

void main() {
  setUpAll(_loadRoboto);

  final cases = <(String, Size, Brightness, double)>[
    ('360x640 light', const Size(360, 640), Brightness.light, 1.0),
    ('360x640 dark', const Size(360, 640), Brightness.dark, 1.0),
    ('412x915 light', const Size(412, 915), Brightness.light, 1.0),
    ('360x640 light text 1.3x', const Size(360, 640), Brightness.light, 1.3),
  ];

  for (final c in cases) {
    testWidgets('no layout errors: ${c.$1}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = c.$2;
      tester.platformDispatcher.textScaleFactorTestValue = c.$4;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final container = ProviderContainer();
      // Give every tab something to render: a finished video + audio, one active.
      final notifier = container.read(downloadsProvider.notifier);
      final item = MockMediaData.feed[1]; // 3:27, finishes quickly
      final formats = DownloadFormat.forItem(item);
      notifier
        ..start(item, formats.firstWhere((f) => f.id == 'v360'))
        ..start(item, formats.firstWhere((f) => f.id == 'mp3_128'));
      container.read(nowPlayingProvider.notifier).play(item);

      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: _theme(c.$3), home: const MediaHubShell()),
      ));
      await tester.pump();

      for (final tab in ['HOME', 'MUSIC', 'MY FILES', 'ME']) {
        await tester.tap(find.text(tab));
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull, reason: '$tab @ ${c.$1}');
      }

      // Finished list tiles + vault tab.
      await tester.pump(const Duration(seconds: 20));
      await tester.tap(find.text('MY FILES'));
      await tester.pump(const Duration(milliseconds: 400));
      for (final label in ['Videos', 'Music']) {
        await tester.tap(find.text(label).last);
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull, reason: '$label @ ${c.$1}');
      }

      // Stop timers before the invariant check.
      await tester.pumpWidget(const SizedBox());
      container.dispose();
    });
  }

  testWidgets('player screen lays out on a small phone', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(ProviderScope(child: MaterialApp(theme: _theme(Brightness.light), home: VideoPlayerScreen(item: MockMediaData.feed.first))));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
