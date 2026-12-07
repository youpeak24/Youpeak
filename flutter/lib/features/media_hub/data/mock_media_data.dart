import 'package:flutter/material.dart';
import 'package:youpeak/features/media_hub/models/media_models.dart';

/// Placeholder content so the hub renders without a backend.
abstract final class MockMediaData {
  /// Public sample clip the in-app players stream.
  static const String sampleVideoUrl = 'https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4';
  static const String sampleShortUrl = 'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4';

  static String _thumb(String seed) => 'https://picsum.photos/seed/$seed/800/450';
  static String _avatar(String seed) => 'https://picsum.photos/seed/av-$seed/160/160';
  static String _vertical(String seed) => 'https://picsum.photos/seed/$seed/540/960';

  static final List<VideoItem> feed = [
    VideoItem(
      id: 'tm-love-2026',
      title: 'Trending songs that make you fall in love | 2026 | Tamil & Malayalam playlist #aesthetic #music #love',
      channel: 'Luna Bunny',
      thumbnail: _thumb('love2026'),
      avatar: _avatar('luna'),
      views: '1.9M',
      duration: '5:26',
      age: '2mo ago',
      category: MediaCategory.music,
    ),
    VideoItem(
      id: 'top-hits-2026',
      title: 'Top Hits 2026 ~ Trending Songs 2026 ~ Top Songs 2026 Top Music',
      channel: 'Revive Music',
      thumbnail: _thumb('tophits'),
      avatar: _avatar('revive'),
      views: '65M',
      duration: '3:27',
      age: '1y ago',
      category: MediaCategory.trending,
    ),
    VideoItem(
      id: 'anirudh-live',
      title: 'Anirudh Ravichander Live in Concert — Best Tamil Hits Non-Stop Jukebox',
      channel: 'Sun Music Tamil',
      thumbnail: _thumb('anirudh'),
      avatar: _avatar('sun'),
      views: '12M',
      duration: '48:12',
      age: '3mo ago',
      category: MediaCategory.music,
    ),
    VideoItem(
      id: 'arrahman-melodies',
      title: 'A.R. Rahman Evergreen Melodies | 90s Tamil Love Songs Collection',
      channel: 'Think Music India',
      thumbnail: _thumb('arrahman'),
      avatar: _avatar('think'),
      views: '43M',
      duration: '1:02:40',
      age: '4y ago',
      category: MediaCategory.music,
    ),
    VideoItem(
      id: 'movie-trailer-leo',
      title: 'Blockbuster Official Trailer — In Cinemas This Friday | Tamil | Telugu | Hindi',
      channel: 'Lyca Productions',
      thumbnail: _thumb('trailer1'),
      avatar: _avatar('lyca'),
      views: '28M',
      duration: '2:47',
      age: '6mo ago',
      category: MediaCategory.movies,
    ),
    VideoItem(
      id: 'bgmi-clutch',
      title: 'Insane 1v4 Clutch — Ranked Conqueror Lobby Highlights',
      channel: 'Tamil Gamer Zone',
      thumbnail: _thumb('gaming1'),
      avatar: _avatar('gamer'),
      views: '860K',
      duration: '12:05',
      age: '5d ago',
      category: MediaCategory.gaming,
    ),
    VideoItem(
      id: 'global-pop-mix',
      title: 'Global Pop Hits 2026 — Billboard Top 50 Official Mix',
      channel: 'Chart Masters',
      thumbnail: _thumb('globalpop'),
      avatar: _avatar('chart'),
      views: '210M',
      duration: '3:58',
      age: '8mo ago',
      category: MediaCategory.trending,
    ),
    VideoItem(
      id: 'lofi-chill',
      title: 'Lofi Hip Hop Radio — Beats to Relax / Study to',
      channel: 'Chillhop Music',
      thumbnail: _thumb('lofi'),
      avatar: _avatar('chill'),
      views: '98M',
      duration: '2:15:00',
      age: '2y ago',
      category: MediaCategory.music,
    ),
    VideoItem(
      id: 'movie-scenes',
      title: 'Top 10 Mass Scenes of Tamil Cinema | Goosebumps Guaranteed',
      channel: 'Cine Corner',
      thumbnail: _thumb('mass10'),
      avatar: _avatar('cine'),
      views: '3.4M',
      duration: '14:33',
      age: '1mo ago',
      category: MediaCategory.movies,
    ),
    VideoItem(
      id: 'gta-walkthrough',
      title: 'Open World Racing Game — Full Walkthrough Part 1 (No Commentary)',
      channel: 'GameVerse',
      thumbnail: _thumb('racing'),
      avatar: _avatar('verse'),
      views: '5.1M',
      duration: '28:44',
      age: '9mo ago',
      category: MediaCategory.gaming,
    ),
    VideoItem(
      id: 'trending-dance',
      title: 'Kuthu Dance Mashup 2026 | Wedding Special Tamil Beats',
      channel: 'Dance Beats TV',
      thumbnail: _thumb('kuthu'),
      avatar: _avatar('dance'),
      views: '7.7M',
      duration: '6:09',
      age: '3w ago',
      category: MediaCategory.trending,
    ),
    VideoItem(
      id: 'indie-acoustic',
      title: 'Indie Acoustic Sessions — Malayalam & Tamil Unplugged',
      channel: 'Aalaap Studio',
      thumbnail: _thumb('indie'),
      avatar: _avatar('aalaap'),
      views: '1.1M',
      duration: '4:41',
      age: '2mo ago',
      category: MediaCategory.music,
    ),
  ];

  static final List<VideoItem> shorts = [
    for (final s in const [
      ('short-1', 'Sunset vibes on Marina Beach 🌅 #chennai', 'Chennai Diaries', '2.4M'),
      ('short-2', 'This beat drop is unreal 🔥 #tamilsongs', 'Beat Lab', '860K'),
      ('short-3', 'Street food tour in 30 seconds 🍜', 'Foodie Nomad', '5.2M'),
      ('short-4', 'Cricket trick shot you must try 🏏', 'Sports Shots', '1.3M'),
      ('short-5', 'Rain + filter coffee = peace ☕', 'Mindful Moments', '3.8M'),
      ('short-6', 'Guitar cover of an evergreen melody 🎸', 'Strings & Co', '970K'),
    ])
      VideoItem(
        id: s.$1,
        title: s.$2,
        channel: s.$3,
        thumbnail: _vertical(s.$1),
        avatar: _avatar(s.$3),
        views: s.$4,
        duration: '0:30',
        age: '1w ago',
        category: MediaCategory.trending,
        isShort: true,
      ),
  ];

  /// Related list for the player: everything except the playing item.
  static List<VideoItem> related(VideoItem item) => feed.where((v) => v.id != item.id).take(8).toList();

  static const List<String> searchSuggestions = [
    'tamil songs 2026',
    'anirudh hits',
    'ar rahman melodies',
    'latest movie trailers',
    'lofi beats to study',
    'kuthu songs',
    'malayalam love songs',
    'bgmi highlights',
  ];

  static const List<SiteEntry> sites = [
    SiteEntry(name: 'YouTube', url: 'https://m.youtube.com', category: SiteCategory.video, color: Color(0xFFFF0000), icon: Icons.play_arrow_rounded),
    SiteEntry(name: 'Instagram', url: 'https://www.instagram.com', category: SiteCategory.social, color: Color(0xFFD62976), icon: Icons.photo_camera_outlined),
    SiteEntry(name: 'Facebook', url: 'https://m.facebook.com', category: SiteCategory.social, color: Color(0xFF1877F2), icon: Icons.facebook_rounded),
    SiteEntry(name: 'X', url: 'https://x.com', category: SiteCategory.social, color: Color(0xFF14171A), icon: Icons.close_rounded),
    SiteEntry(name: 'Pinterest', url: 'https://www.pinterest.com', category: SiteCategory.social, color: Color(0xFFE60023), icon: Icons.push_pin_rounded),
    SiteEntry(name: 'Reddit', url: 'https://www.reddit.com', category: SiteCategory.social, color: Color(0xFFFF4500), icon: Icons.forum_rounded),
    SiteEntry(name: 'Dailymotion', url: 'https://www.dailymotion.com', category: SiteCategory.video, color: Color(0xFF0066DC), icon: Icons.smart_display_rounded),
    SiteEntry(name: 'Vimeo', url: 'https://vimeo.com', category: SiteCategory.video, color: Color(0xFF1AB7EA), icon: Icons.videocam_rounded),
    SiteEntry(name: 'Twitch', url: 'https://www.twitch.tv', category: SiteCategory.video, color: Color(0xFF9146FF), icon: Icons.live_tv_rounded),
    SiteEntry(name: 'Spotify', url: 'https://open.spotify.com', category: SiteCategory.music, color: Color(0xFF1DB954), icon: Icons.graphic_eq_rounded),
    SiteEntry(name: 'SoundCloud', url: 'https://soundcloud.com', category: SiteCategory.music, color: Color(0xFFFF5500), icon: Icons.cloud_rounded),
    SiteEntry(name: 'JioSaavn', url: 'https://www.jiosaavn.com', category: SiteCategory.music, color: Color(0xFF2BC5B4), icon: Icons.music_note_rounded),
    SiteEntry(name: 'Google', url: 'https://www.google.com', category: SiteCategory.tools, color: Color(0xFF4285F4), icon: Icons.search_rounded),
    SiteEntry(name: 'Translate', url: 'https://translate.google.com', category: SiteCategory.tools, color: Color(0xFF4285F4), icon: Icons.translate_rounded),
    SiteEntry(name: 'Wikipedia', url: 'https://www.wikipedia.org', category: SiteCategory.tools, color: Color(0xFF636466), icon: Icons.menu_book_rounded),
    SiteEntry(name: 'Speed Test', url: 'https://fast.com', category: SiteCategory.tools, color: Color(0xFF000000), icon: Icons.speed_rounded),
  ];

  static const List<String> downloadPaths = [
    '/storage/emulated/0/Youpeak',
    '/storage/emulated/0/Download/Youpeak',
    '/storage/emulated/0/Movies/Youpeak',
  ];
}
