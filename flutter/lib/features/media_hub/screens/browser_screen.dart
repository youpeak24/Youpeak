import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:youpeak/features/media_hub/data/mock_media_data.dart';
import 'package:youpeak/features/media_hub/models/media_models.dart';
import 'package:youpeak/features/media_hub/providers/media_hub_providers.dart';
import 'package:youpeak/features/media_hub/widgets/download_bottom_sheet.dart';
import 'package:youpeak/features/media_hub/widgets/hub_common.dart';

/// Media found on a page by [_BrowserTab.detect].
class _DetectedMedia {
  const _DetectedMedia({required this.title, this.image = '', this.seconds = 0});
  final String title;
  final String image;
  final int seconds;
}

class _BrowserTab {
  WebViewController? controller;
  String url = '';
  String title = 'New tab';
  bool loading = false;
  int progress = 0;
  bool canBack = false;
  bool canForward = false;
  _DetectedMedia? media;

  bool get isStart => url.isEmpty;
  Uri? get uri => Uri.tryParse(url);
  String get host => (uri?.host ?? '').replaceFirst('www.', '');
}

/// Search / URL entry + the in-app smart browser.
///
/// Opened by the search bar (focused, empty), the platform tiles
/// ([initialInput] = a site URL), the Sites directory and Quick tools.
/// The floating download button detects media on the current page.
class SearchAndBrowserScreen extends ConsumerStatefulWidget {
  const SearchAndBrowserScreen({super.key, this.initialInput, this.autofocus = false});

  final String? initialInput;
  final bool autofocus;

  @override
  ConsumerState<SearchAndBrowserScreen> createState() => _SearchAndBrowserScreenState();
}

class _SearchAndBrowserScreenState extends ConsumerState<SearchAndBrowserScreen> {
  final List<_BrowserTab> _tabs = [_BrowserTab()];
  int _current = 0;
  final _address = TextEditingController();
  final _focus = FocusNode();
  String? _clipboard;

  _BrowserTab get _tab => _tabs[_current];

  static bool get _webViewSupported => !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus) _readClipboard();
      if (mounted) setState(() {});
    });
    final initial = widget.initialInput;
    if (initial != null && initial.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _go(initial));
    } else if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
    }
  }

  @override
  void dispose() {
    _address.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _readClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (mounted) setState(() => _clipboard = (text == null || text.isEmpty) ? null : text);
  }

  WebViewController _createController(_BrowserTab tab) {
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            if (!mounted) return;
            setState(() {
              tab.url = url;
              tab.loading = true;
              tab.progress = 0;
              tab.media = null;
            });
            _syncAddress(tab);
          },
          onProgress: (p) {
            if (mounted) setState(() => tab.progress = p);
          },
          onUrlChange: (change) {
            final url = change.url;
            if (!mounted || url == null) return;
            setState(() => tab.url = url);
            _syncAddress(tab);
            // Single-page sites (YouTube, Instagram) change URL without a reload.
            Future<void>.delayed(const Duration(milliseconds: 900), () => _detect(tab));
          },
          onPageFinished: (url) async {
            if (!mounted) return;
            final title = await tab.controller?.getTitle() ?? '';
            final back = await tab.controller?.canGoBack() ?? false;
            final fwd = await tab.controller?.canGoForward() ?? false;
            if (!mounted) return;
            setState(() {
              tab.url = url;
              tab.title = title.isEmpty ? tab.host : title;
              tab.loading = false;
              tab.canBack = back;
              tab.canForward = fwd;
            });
            _syncAddress(tab);
            ref.read(historyProvider.notifier).record(tab.title, url);
            _detect(tab);
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame ?? false) {
              if (mounted) setState(() => tab.loading = false);
            }
          },
        ),
      );
    return controller;
  }

  void _syncAddress(_BrowserTab tab) {
    if (identical(tab, _tab) && !_focus.hasFocus) _address.text = tab.url;
  }

  static bool _isMediaPage(Uri uri) {
    final host = uri.host.replaceFirst('www.', '').replaceFirst('m.', '');
    final path = uri.path;
    if (host == 'youtube.com') return path.startsWith('/watch') || path.startsWith('/shorts');
    if (host == 'youtu.be') return true;
    if (host == 'instagram.com') return path.startsWith('/reel') || path.startsWith('/p/') || path.startsWith('/tv');
    if (host == 'facebook.com') return path.contains('/watch') || path.contains('/reel') || path.contains('/videos');
    return const ['vimeo.com', 'dailymotion.com', 'twitch.tv', 'soundcloud.com', 'tiktok.com', 'x.com', 'twitter.com'].any((h) => host == h || host.endsWith('.$h')) && path.length > 1;
  }

  /// Looks for playable media on the loaded page: a media-site content URL, or
  /// a `<video>` / `<audio>` element in the DOM.
  Future<void> _detect(_BrowserTab tab) async {
    final controller = tab.controller;
    final uri = tab.uri;
    if (controller == null || uri == null || !mounted) return;
    var elements = 0;
    var image = '';
    var seconds = 0;
    try {
      final raw = await controller.runJavaScriptReturningResult(
        "(function(){var m=document.querySelectorAll('video,audio');var og=document.querySelector('meta[property=\"og:image\"]');"
        "var d=0;for(var i=0;i<m.length;i++){if(isFinite(m[i].duration)){d=Math.max(d,m[i].duration);}}"
        "return JSON.stringify({n:m.length,og:og?og.content:'',d:Math.round(d)});})()",
      );
      var text = raw.toString();
      if (text.startsWith('"')) text = jsonDecode(text) as String;
      final data = jsonDecode(text) as Map<String, dynamic>;
      elements = (data['n'] as num?)?.toInt() ?? 0;
      image = (data['og'] as String?) ?? '';
      seconds = (data['d'] as num?)?.toInt() ?? 0;
    } catch (_) {
      // Pages that block script evaluation fall back to URL-based detection.
    }
    if (!mounted) return;
    final found = elements > 0 || _isMediaPage(uri);
    setState(() => tab.media = found ? _DetectedMedia(title: tab.title.isEmpty ? tab.host : tab.title, image: image, seconds: seconds) : null);
  }

  void _go(String input) {
    final text = input.trim();
    if (text.isEmpty) return;
    final uri = resolveAddress(text);
    _focus.unfocus();
    final tab = _tab;
    setState(() {
      tab.url = uri.toString();
      tab.title = uri.host.replaceFirst('www.', '');
      tab.loading = _webViewSupported;
      tab.media = null;
      if (_webViewSupported) tab.controller ??= _createController(tab);
    });
    _address.text = tab.url;
    tab.controller?.loadRequest(uri);
  }

  void _goHome() {
    _focus.unfocus();
    setState(() {
      final tab = _tab;
      tab.controller = null;
      tab.url = '';
      tab.title = 'New tab';
      tab.loading = false;
      tab.media = null;
      tab.canBack = false;
      tab.canForward = false;
    });
    _address.clear();
  }

  Future<void> _handleBack() async {
    if (_focus.hasFocus) {
      _focus.unfocus();
      return;
    }
    final tab = _tab;
    if (tab.controller != null && await tab.controller!.canGoBack()) {
      await tab.controller!.goBack();
    } else if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _openDownload() {
    final media = _tab.media;
    if (media == null) {
      showHubSnack(context, 'No downloadable media found yet. Open a video, let it load, then tap again.', icon: Icons.search_off_rounded);
      return;
    }
    final seconds = media.seconds > 0 ? media.seconds : 180;
    final item = VideoItem(
      id: 'web-${_tab.url.hashCode.abs()}',
      title: media.title,
      channel: _tab.host,
      thumbnail: media.image,
      avatar: '',
      views: '—',
      duration: formatDuration(seconds),
      age: 'from web',
      category: MediaCategory.all,
    );
    showDownloadSheet(context, item);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tab = _tab;
    final showSuggestions = tab.isStart || _focus.hasFocus;
    final bookmarks = ref.watch(bookmarksProvider);
    final bookmarked = bookmarks.any((b) => b.url == tab.url);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: Column(children: [
            _buildAddressBar(cs, tab),
            SizedBox(
              height: 2,
              child: tab.loading ? LinearProgressIndicator(value: tab.progress == 0 ? null : tab.progress / 100, color: cs.primary, backgroundColor: Colors.transparent) : null,
            ),
            Expanded(
              child: Stack(children: [
                Positioned.fill(child: tab.isStart ? const SizedBox.shrink() : _buildPage(tab)),
                if (showSuggestions) Positioned.fill(child: _buildSuggestions(cs)),
                if (!tab.isStart && !_focus.hasFocus)
                  Positioned(right: 16, bottom: 16, child: _PulsingDownloadFab(detected: tab.media != null, onTap: _openDownload)),
              ]),
            ),
            _buildToolbar(cs, tab, bookmarked),
          ]),
        ),
      ),
    );
  }

  Widget _buildAddressBar(ColorScheme cs, _BrowserTab tab) {
    final theme = Theme.of(context);
    final secure = tab.url.startsWith('https://');
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 12, 6),
      child: Row(children: [
        IconButton(tooltip: 'Back', icon: Icon(Icons.arrow_back_rounded, color: cs.onSurface), onPressed: _handleBack),
        Expanded(
          child: Container(
            height: 44,
            padding: const EdgeInsets.only(left: 12, right: 4),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _focus.hasFocus ? cs.primary : theme.dividerColor.withValues(alpha: 0.2), width: _focus.hasFocus ? 1.4 : 1),
              boxShadow: softShadow(context),
            ),
            child: Row(children: [
              Icon(tab.isStart || _focus.hasFocus ? Icons.search_rounded : (secure ? Icons.lock_rounded : Icons.public_rounded), size: 18, color: cs.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _address,
                  focusNode: _focus,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.go,
                  autocorrect: false,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: _go,
                  onTap: () => _address.selection = TextSelection(baseOffset: 0, extentOffset: _address.text.length),
                  style: TextStyle(fontSize: 14.5, color: cs.onSurface),
                  decoration: InputDecoration.collapsed(hintText: 'Search or enter url', hintStyle: TextStyle(color: cs.onSurfaceVariant)),
                ),
              ),
              if (_address.text.isNotEmpty && _focus.hasFocus)
                IconButton(
                  tooltip: 'Clear',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.close_rounded, size: 18, color: cs.onSurfaceVariant),
                  onPressed: () => setState(_address.clear),
                )
              else if (_address.text.isEmpty)
                IconButton(
                  tooltip: 'Paste URL',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.content_paste_rounded, size: 18, color: cs.primary),
                  onPressed: _pasteAndGo,
                )
              else if (!_focus.hasFocus)
                IconButton(
                  tooltip: 'Refresh',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.refresh_rounded, size: 20, color: cs.onSurfaceVariant),
                  onPressed: () => tab.controller?.reload(),
                ),
            ]),
          ),
        ),
        if (_focus.hasFocus) ...[
          const SizedBox(width: 6),
          FilledButton(
            onPressed: () => _go(_address.text),
            style: FilledButton.styleFrom(minimumSize: const Size(52, 44), padding: const EdgeInsets.symmetric(horizontal: 14)),
            child: const Text('Go'),
          ),
        ],
      ]),
    );
  }

  Future<void> _pasteAndGo() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (!mounted) return;
    if (text.isEmpty) {
      showHubSnack(context, 'Clipboard is empty', icon: Icons.content_paste_off_rounded);
      return;
    }
    _address.text = text;
    _go(text);
  }

  Widget _buildPage(_BrowserTab tab) {
    final cs = Theme.of(context).colorScheme;
    final controller = tab.controller;
    if (controller == null || !_webViewSupported) {
      return HubEmpty(
        icon: Icons.open_in_browser_rounded,
        title: 'In-app browser needs a phone',
        message: 'The embedded browser runs on Android and iOS. You can open ${tab.host.isEmpty ? 'this page' : tab.host} in your system browser instead.',
        action: FilledButton.icon(
          onPressed: () => launchUrl(Uri.parse(tab.url), mode: LaunchMode.externalApplication),
          icon: const Icon(Icons.open_in_new_rounded),
          label: const Text('Open externally'),
        ),
      );
    }
    return ColoredBox(color: cs.surface, child: WebViewWidget(controller: controller));
  }

  Widget _buildSuggestions(ColorScheme cs) {
    final query = _address.text.trim();
    final history = ref.watch(historyProvider);
    final bookmarks = ref.watch(bookmarksProvider);
    final isUrlLike = query.isNotEmpty && !query.contains(' ') && query.contains('.');

    Widget row(IconData icon, String text, {String? sub, VoidCallback? onTap, Widget? trailing}) => ListTile(
          dense: true,
          leading: Icon(icon, color: cs.onSurfaceVariant, size: 22),
          title: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: cs.onSurface, fontWeight: FontWeight.w600)),
          subtitle: sub == null ? null : Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
          trailing: trailing,
          onTap: onTap,
        );

    Widget label(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Text(text.toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.6, color: cs.onSurfaceVariant)),
        );

    final suggestions = query.isEmpty ? MockMediaData.searchSuggestions : MockMediaData.searchSuggestions.where((s) => s.contains(query.toLowerCase())).toList();

    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        if (query.isNotEmpty) row(isUrlLike ? Icons.language_rounded : Icons.search_rounded, isUrlLike ? 'Open $query' : 'Search "$query"', onTap: () => _go(query)),
        if (_clipboard != null && query.isEmpty)
          row(Icons.content_paste_rounded, 'Paste copied link', sub: _clipboard, onTap: () => _go(_clipboard!), trailing: Icon(Icons.north_west_rounded, size: 16, color: cs.primary)),
        if (query.isEmpty && bookmarks.isNotEmpty) ...[
          label('Bookmarks'),
          SizedBox(
            height: 44,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
              for (final b in bookmarks)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    avatar: Icon(b.icon ?? Icons.bookmark_rounded, size: 16, color: cs.primary),
                    label: Text(b.name),
                    onPressed: () => _go(b.url),
                    backgroundColor: cs.surface,
                    side: BorderSide(color: cs.outlineVariant),
                  ),
                ),
            ]),
          ),
        ],
        if (query.isEmpty && history.isNotEmpty) ...[
          label('Recent'),
          for (final h in history.take(5)) row(Icons.history_rounded, h.title, sub: h.url, onTap: () => _go(h.url)),
        ],
        label(query.isEmpty ? 'Trending searches' : 'Suggestions'),
        for (final s in suggestions)
          row(Icons.trending_up_rounded, s, onTap: () {
            _address.text = s;
            _go(s);
          }),
      ]),
    );
  }

  Widget _buildToolbar(ColorScheme cs, _BrowserTab tab, bool bookmarked) {
    Widget btn(IconData icon, String tip, VoidCallback? onTap, {Color? color}) => Expanded(
          child: IconButton(tooltip: tip, icon: Icon(icon, color: onTap == null ? cs.onSurface.withValues(alpha: 0.3) : (color ?? cs.onSurface)), onPressed: onTap),
        );

    return Container(
      decoration: BoxDecoration(color: cs.surface, border: Border(top: BorderSide(color: cs.outlineVariant)), boxShadow: [BoxShadow(color: Theme.of(context).shadowColor.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, -2))]),
      child: Row(children: [
        btn(Icons.arrow_back_ios_new_rounded, 'Go back', tab.canBack ? () => tab.controller?.goBack().then((_) => _refreshNav(tab)) : null),
        btn(Icons.arrow_forward_ios_rounded, 'Go forward', tab.canForward ? () => tab.controller?.goForward().then((_) => _refreshNav(tab)) : null),
        btn(Icons.refresh_rounded, 'Refresh', tab.isStart ? null : () => tab.controller?.reload()),
        btn(Icons.home_rounded, 'Start page', tab.isStart ? null : _goHome),
        btn(
          bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
          bookmarked ? 'Remove bookmark' : 'Add bookmark',
          tab.isStart ? null : () => _toggleBookmark(tab, bookmarked),
          color: bookmarked ? cs.primary : null,
        ),
        Expanded(
          child: IconButton(
            tooltip: 'Tabs',
            onPressed: _showTabs,
            icon: Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), border: Border.all(color: cs.onSurface, width: 1.8)),
              child: Text('${_tabs.length}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: cs.onSurface)),
            ),
          ),
        ),
      ]),
    );
  }

  Future<void> _refreshNav(_BrowserTab tab) async {
    final back = await tab.controller?.canGoBack() ?? false;
    final fwd = await tab.controller?.canGoForward() ?? false;
    if (!mounted) return;
    setState(() {
      tab.canBack = back;
      tab.canForward = fwd;
    });
  }

  void _toggleBookmark(_BrowserTab tab, bool bookmarked) {
    final notifier = ref.read(bookmarksProvider.notifier);
    final site = SiteEntry(name: tab.title.isEmpty ? tab.host : tab.title, url: tab.url, category: SiteCategory.tools, color: Theme.of(context).colorScheme.primary, icon: Icons.bookmark_rounded);
    if (bookmarked) {
      notifier.remove(site);
      showHubSnack(context, 'Bookmark removed', icon: Icons.bookmark_remove_rounded);
    } else {
      notifier.add(site);
      showHubSnack(context, 'Bookmarked', icon: Icons.bookmark_added_rounded);
    }
  }

  void _showTabs() {
    _focus.unfocus();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => StatefulBuilder(builder: (sheetContext, setSheet) {
        final cs = Theme.of(sheetContext).colorScheme;
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.7),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SheetHeader(title: '${_tabs.length} ${_tabs.length == 1 ? 'tab' : 'tabs'}'),
              Flexible(
                child: ListView(shrinkWrap: true, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
                  for (var i = 0; i < _tabs.length; i++)
                    Card(
                      color: i == _current ? cs.primaryContainer : cs.surface,
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: i == _current ? cs.primary : cs.outlineVariant)),
                      child: ListTile(
                        leading: Icon(_tabs[i].isStart ? Icons.add_box_outlined : Icons.public_rounded, color: cs.primary),
                        title: Text(_tabs[i].title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, color: cs.onSurface)),
                        subtitle: Text(_tabs[i].isStart ? 'Start page' : _tabs[i].url, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                        trailing: IconButton(
                          tooltip: 'Close tab',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            setState(() {
                              if (_tabs.length == 1) {
                                _tabs[0] = _BrowserTab();
                                _current = 0;
                              } else {
                                _tabs.removeAt(i);
                                if (_current >= _tabs.length) _current = _tabs.length - 1;
                              }
                            });
                            _address.text = _tab.url;
                            setSheet(() {});
                          },
                        ),
                        onTap: () {
                          setState(() => _current = i);
                          _address.text = _tab.url;
                          Navigator.of(sheetContext).pop();
                        },
                      ),
                    ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: () {
                      setState(() {
                        _tabs.add(_BrowserTab());
                        _current = _tabs.length - 1;
                      });
                      _address.clear();
                      Navigator.of(sheetContext).pop();
                      _focus.requestFocus();
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('New tab'),
                  ),
                ),
              ),
            ]),
          ),
        );
      }),
    );
  }
}

/// Bottom-right download button: pulses; shows a check when media is detected.
class _PulsingDownloadFab extends StatefulWidget {
  const _PulsingDownloadFab({required this.detected, required this.onTap});
  final bool detected;
  final VoidCallback onTap;

  @override
  State<_PulsingDownloadFab> createState() => _PulsingDownloadFabState();
}

class _PulsingDownloadFabState extends State<_PulsingDownloadFab> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));

  @override
  void initState() {
    super.initState();
    if (widget.detected) _pulse.repeat();
  }

  @override
  void didUpdateWidget(covariant _PulsingDownloadFab old) {
    super.didUpdateWidget(old);
    if (widget.detected && !_pulse.isAnimating) _pulse.repeat();
    if (!widget.detected && _pulse.isAnimating) _pulse.stop();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      label: widget.detected ? 'Download detected media' : 'Download — no media detected yet',
      child: SizedBox(
        width: 76,
        height: 76,
        child: Stack(alignment: Alignment.center, children: [
          if (widget.detected && !reduce)
            AnimatedBuilder(
              animation: _pulse,
              builder: (_, __) => Container(
                width: 56 + 20 * _pulse.value,
                height: 56 + 20 * _pulse.value,
                decoration: BoxDecoration(shape: BoxShape.circle, color: cs.primary.withValues(alpha: 0.28 * (1 - _pulse.value))),
              ),
            ),
          Material(
            color: widget.detected ? cs.primary : cs.surfaceContainerHighest,
            elevation: 5,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: widget.onTap,
              child: SizedBox(
                width: 56,
                height: 56,
                child: Stack(alignment: Alignment.center, children: [
                  Icon(Icons.download_rounded, color: widget.detected ? cs.onPrimary : cs.onSurfaceVariant, size: 28),
                  if (widget.detected) Positioned(right: 9, top: 9, child: Container(width: 12, height: 12, decoration: BoxDecoration(color: cs.tertiary, shape: BoxShape.circle, border: Border.all(color: cs.primary, width: 1.5)))),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
