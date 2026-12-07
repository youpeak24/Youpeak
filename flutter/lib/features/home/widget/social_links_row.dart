import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:youpeak/core/platform/platform_info.dart';
import 'package:youpeak/core/theme/app_color.dart';
import 'package:youpeak/core/theme/app_tokens.dart';
import 'package:youpeak/features/media_hub/widgets/platform_tiles.dart';
import 'package:youpeak/main.dart';
import 'package:youpeak/shared/widgets/app_pressable.dart';

/// One destination in the social row.
class SocialLink {
  const SocialLink({required this.label, required this.url, required this.face});

  final String label;
  final String url;
  final Widget face;
}

/// The links shown on Home, in order. Each face is drawn in the platform's
/// own colours, so the tiles match the platforms' recognisable app icons.
const List<SocialLink> socialLinks = [
  SocialLink(label: 'YouTube', url: 'https://m.youtube.com', face: YoutubeFace()),
  SocialLink(label: 'Instagram', url: 'https://www.instagram.com', face: InstagramFace()),
  SocialLink(label: 'Facebook', url: 'https://m.facebook.com', face: FacebookFace()),
  SocialLink(label: 'X', url: 'https://x.com', face: XFace()),
  SocialLink(label: 'TikTok', url: 'https://www.tiktok.com', face: TikTokFace()),
  SocialLink(label: 'WhatsApp', url: 'https://web.whatsapp.com', face: WhatsAppFace()),
  SocialLink(label: 'Telegram', url: 'https://web.telegram.org', face: TelegramFace()),
  SocialLink(label: 'Pinterest', url: 'https://www.pinterest.com', face: PinterestFace()),
  SocialLink(label: 'LinkedIn', url: 'https://www.linkedin.com', face: LinkedInFace()),
  SocialLink(label: 'Google', url: 'https://www.google.com', face: GoogleFace()),
];

/// Opens [link]: an in-app browser on the phone, a new tab on the web
/// (where an embedded web view isn't available).
Future<void> openSocialLink(SocialLink link) async {
  if (PlatformInfo.isWeb) {
    await launchUrl(Uri.parse(link.url), mode: LaunchMode.externalApplication);
    return;
  }
  await Get.to(() => SocialBrowserView(link: link));
}

/// Horizontally scrolling row of social tiles, shown under the search bar.
class SocialLinksRow extends StatelessWidget {
  const SocialLinksRow({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 80,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
        itemCount: socialLinks.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final link = socialLinks[index];
          return Semantics(
            button: true,
            label: 'Open ${link.label}',
            excludeSemantics: true,
            child: AppPressable(
              onTap: () {
                AppHaptics.tap();
                openSocialLink(link);
              },
              pressedScale: 0.92,
              child: SizedBox(
                width: 64,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(width: 46, height: 46, child: link.face),
                    const SizedBox(height: 5),
                    Obx(
                      () => Text(
                        link.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.urbanist(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: isDarkMode.value ? AppColor.mutedTextDark : AppColor.mutedText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A minimal in-app browser: progress bar, back/forward, reload and "open
/// in browser".
class SocialBrowserView extends StatefulWidget {
  const SocialBrowserView({super.key, required this.link});

  final SocialLink link;

  @override
  State<SocialBrowserView> createState() => _SocialBrowserViewState();
}

class _SocialBrowserViewState extends State<SocialBrowserView> {
  late final WebViewController _controller;
  int _progress = 0;
  bool _canBack = false;
  String _title = '';

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
          onPageFinished: (_) async {
            final back = await _controller.canGoBack();
            final title = await _controller.getTitle();
            if (mounted) {
              setState(() {
                _canBack = back;
                _title = title ?? '';
              });
            }
          },
          // Hand app-scheme links (intent:, whatsapp:, tg:) to the system.
          onNavigationRequest: (request) {
            final scheme = Uri.tryParse(request.url)?.scheme ?? '';
            if (scheme == 'http' || scheme == 'https' || scheme == 'about' || scheme == 'data') {
              return NavigationDecision.navigate;
            }
            launchUrl(Uri.parse(request.url), mode: LaunchMode.externalApplication).catchError((_) => false);
            return NavigationDecision.prevent;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.link.url));
  }

  Future<bool> _onBack() async {
    if (await _controller.canGoBack()) {
      await _controller.goBack();
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final dark = isDarkMode.value;
    return PopScope(
      canPop: !_canBack,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _onBack()) Get.back();
      },
      child: Scaffold(
        appBar: AppBar(
          elevation: 0,
          backgroundColor: dark ? AppColor.mainDark : AppColor.white,
          titleSpacing: 0,
          leading: IconButton(tooltip: 'Close', icon: const Icon(Icons.close_rounded), onPressed: Get.back),
          title: Row(
            children: [
              SizedBox(width: 30, height: 30, child: widget.link.face),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _title.isEmpty ? widget.link.label : _title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.urbanist(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(tooltip: 'Reload', icon: const Icon(Icons.refresh_rounded), onPressed: _controller.reload),
            IconButton(
              tooltip: 'Open in browser',
              icon: const Icon(Icons.open_in_new_rounded),
              onPressed: () => launchUrl(Uri.parse(widget.link.url), mode: LaunchMode.externalApplication),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(2),
            child: _progress < 100
                ? LinearProgressIndicator(value: _progress / 100, minHeight: 2, color: AppColor.primaryColor, backgroundColor: Colors.transparent)
                : const SizedBox(height: 2),
          ),
        ),
        body: WebViewWidget(controller: _controller),
      ),
    );
  }
}
