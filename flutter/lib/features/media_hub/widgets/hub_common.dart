import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Opens [page] while keeping the hub's resolved theme (the in-hub theme
/// switch applies only inside the hub, so pushed routes must inherit it).
Future<T?> pushHub<T>(BuildContext context, Widget page) {
  final theme = Theme.of(context);
  return Navigator.of(context).push<T>(MaterialPageRoute<T>(builder: (_) => Theme(data: theme, child: page)));
}

/// Pops back to the hub shell (or the first route when the hub is the root).
void popToHubShell(BuildContext context) {
  Navigator.of(context).popUntil((r) => r.settings.name == hubShellRouteName || r.isFirst);
}

const String hubShellRouteName = 'media_hub_shell';

void showHubSnack(BuildContext context, String message, {String? actionLabel, VoidCallback? onAction, IconData? icon}) {
  final cs = Theme.of(context).colorScheme;
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        backgroundColor: cs.inverseSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 3),
        content: Row(children: [
          if (icon != null) ...[Icon(icon, color: cs.primaryContainer, size: 20), const SizedBox(width: 10)],
          Expanded(child: Text(message, style: TextStyle(color: cs.onInverseSurface, fontWeight: FontWeight.w600))),
        ]),
        action: actionLabel == null ? null : SnackBarAction(label: actionLabel, textColor: cs.primaryContainer, onPressed: onAction ?? () {}),
      ),
    );
}

Future<void> copyToClipboard(BuildContext context, String text, {String label = 'Link copied'}) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) showHubSnack(context, label, icon: Icons.check_circle_rounded);
}

/// Card-style shadow shared by pills and tiles (spec: theme shadow @ 5%).
List<BoxShadow> softShadow(BuildContext context) => [
      BoxShadow(color: Theme.of(context).shadowColor.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2)),
    ];

/// Network image with a fade-in and a themed placeholder / error state.
class HubImage extends StatelessWidget {
  const HubImage(this.url, {super.key, this.fit = BoxFit.cover, this.fallbackIcon = Icons.play_circle_outline_rounded});

  final String url;
  final BoxFit fit;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (url.isEmpty) {
      return ColoredBox(color: cs.primaryContainer, child: Center(child: Icon(fallbackIcon, color: cs.onPrimaryContainer.withValues(alpha: 0.6), size: 32)));
    }
    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      fadeInDuration: const Duration(milliseconds: 250),
      placeholder: (_, __) => ColoredBox(color: cs.surfaceContainerHigh),
      errorWidget: (_, __, ___) => ColoredBox(
        color: cs.primaryContainer,
        child: Center(child: Icon(fallbackIcon, color: cs.onPrimaryContainer.withValues(alpha: 0.6), size: 32)),
      ),
    );
  }
}

class HubAvatar extends StatelessWidget {
  const HubAvatar(this.url, {super.key, this.size = 36});
  final String url;
  final double size;

  @override
  Widget build(BuildContext context) => ClipOval(child: SizedBox(width: size, height: size, child: HubImage(url, fallbackIcon: Icons.person_rounded)));
}

/// Dark translucent pill used for view-count / duration badges.
class OverlayBadge extends StatelessWidget {
  const OverlayBadge(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.65), borderRadius: BorderRadius.circular(6)),
        child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700, height: 1.1)),
      );
}

/// Grab handle + title used at the top of every bottom sheet.
class SheetHeader extends StatelessWidget {
  const SheetHeader({super.key, this.title, this.subtitle});
  final String? title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Center(
        child: Container(
          margin: const EdgeInsets.only(top: 10, bottom: 14),
          width: 38,
          height: 4,
          decoration: BoxDecoration(color: cs.outlineVariant, borderRadius: BorderRadius.circular(4)),
        ),
      ),
      if (title != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title!, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: cs.onSurface)),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
            ],
          ]),
        ),
    ]);
  }
}

/// Dot that marks activity (new Shorts, active downloads).
class NotifDot extends StatelessWidget {
  const NotifDot({super.key, this.size = 6});
  final double size;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle, border: Border.all(color: cs.surface, width: 1)),
    );
  }
}

/// Empty-state block.
class HubEmpty extends StatelessWidget {
  const HubEmpty({super.key, required this.icon, required this.title, this.message, this.action});
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(color: cs.primaryContainer, shape: BoxShape.circle),
            child: Icon(icon, size: 34, color: cs.onPrimaryContainer),
          ),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: cs.onSurface)),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(message!, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant, height: 1.35)),
          ],
          if (action != null) ...[const SizedBox(height: 16), action!],
        ]),
      ),
    );
  }
}

String formatDuration(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  String two(int n) => n.toString().padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '$m:${two(s)}';
}

/// Resolves what the person typed in the address bar: a URL, a bare domain,
/// or a search phrase.
Uri resolveAddress(String input) {
  final text = input.trim();
  final hasScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(text);
  final looksLikeDomain = RegExp(r'^[^\s/]+\.[a-zA-Z]{2,}(:\d+)?([/?#].*)?$').hasMatch(text);
  if (hasScheme && !text.contains(' ')) return Uri.parse(text);
  if (looksLikeDomain && !text.contains(' ')) return Uri.parse('https://$text');
  return Uri.https('www.google.com', '/search', {'q': text});
}
