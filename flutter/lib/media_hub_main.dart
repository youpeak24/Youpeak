import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youpeak/core/theme/theme_view.dart';
import 'package:youpeak/features/media_hub/screens/media_hub_shell.dart';

/// Standalone entry for the media hub, so it can be run without Firebase,
/// login or the rest of the app:
///
///     flutter run -t lib/media_hub_main.dart
///
/// Inside the full app, open it with
/// `Navigator.of(context).push(MediaHubShell.route())`.
void main() {
  runApp(const ProviderScope(child: _MediaHubApp()));
}

class _MediaHubApp extends StatelessWidget {
  const _MediaHubApp();

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Youpeak',
        debugShowCheckedModeBanner: false,
        theme: Themes.light,
        darkTheme: Themes.dark,
        themeMode: ThemeMode.system,
        home: const MediaHubShell(),
      );
}
