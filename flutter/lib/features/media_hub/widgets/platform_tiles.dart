import 'package:flutter/material.dart';
import 'package:youpeak/features/media_hub/widgets/hub_common.dart';

/// One 48×48 rounded-square tile with a label underneath.
///
/// The tile faces are drawn in code (no bundled brand image files), in each
/// platform's own colours; the Youpeak palette is not used for third-party marks.
class PlatformTile extends StatelessWidget {
  const PlatformTile({super.key, required this.label, required this.face, required this.onTap});

  final String label;
  final Widget face;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(width: 48, height: 48, child: face),
            const SizedBox(height: 6),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: cs.onSurfaceVariant)),
          ]),
        ),
      ),
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({this.color, this.gradient, this.surface = false, required this.child});
  final Color? color;
  final Gradient? gradient;
  final bool surface;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: surface ? cs.surface : color,
        gradient: gradient,
        borderRadius: BorderRadius.circular(14),
        border: surface ? Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.5)) : null,
        boxShadow: softShadow(context),
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}

class YoutubeFace extends StatelessWidget {
  const YoutubeFace({super.key});

  @override
  Widget build(BuildContext context) => _Face(
        color: const Color(0xFFFF0000),
        child: Container(
          width: 30,
          height: 21,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(7)),
          child: const Icon(Icons.play_arrow_rounded, color: Color(0xFFFF0000), size: 20),
        ),
      );
}

class InstagramFace extends StatelessWidget {
  const InstagramFace({super.key});

  @override
  Widget build(BuildContext context) => const _Face(
        gradient: LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [Color(0xFFFEDA75), Color(0xFFFA7E1E), Color(0xFFD62976), Color(0xFF962FBF), Color(0xFF4F5BD5)],
        ),
        child: Icon(Icons.photo_camera_outlined, color: Colors.white, size: 27),
      );
}

class FacebookFace extends StatelessWidget {
  const FacebookFace({super.key});

  @override
  Widget build(BuildContext context) => const _Face(
        color: Color(0xFF1877F2),
        child: Icon(Icons.facebook_rounded, color: Colors.white, size: 34),
      );
}

class GoogleFace extends StatelessWidget {
  const GoogleFace({super.key});

  static const _blue = Color(0xFF4285F4);
  static const _green = Color(0xFF34A853);
  static const _yellow = Color(0xFFFBBC05);
  static const _red = Color(0xFFEA4335);

  @override
  Widget build(BuildContext context) => _Face(
        surface: true,
        child: ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (rect) => const SweepGradient(
            colors: [_blue, _blue, _green, _green, _yellow, _yellow, _red, _red, _blue, _blue],
            stops: [0, 0.125, 0.125, 0.375, 0.375, 0.55, 0.55, 0.9, 0.9, 1],
          ).createShader(rect),
          child: const Text('G', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Colors.white, height: 1.1)),
        ),
      );
}

class SitesFace extends StatelessWidget {
  const SitesFace({super.key});

  @override
  Widget build(BuildContext context) {
    Widget mini(Color c, Widget child) => Container(
          decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(5)),
          alignment: Alignment.center,
          child: child,
        );
    return _Face(
      surface: true,
      child: SizedBox(
        width: 30,
        height: 30,
        child: GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 3,
          crossAxisSpacing: 3,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            mini(const Color(0xFF1877F2), const Text('f', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900, height: 1))),
            mini(const Color(0xFF1DA1F2), const Icon(Icons.alternate_email_rounded, color: Colors.white, size: 10)),
            mini(const Color(0xFFE60023), const Icon(Icons.push_pin_rounded, color: Colors.white, size: 10)),
            mini(const Color(0xFFFF0000), const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 11)),
          ],
        ),
      ),
    );
  }
}

/// Generic face for sites added in the directory.
class SiteFace extends StatelessWidget {
  const SiteFace({super.key, required this.color, this.icon, this.name = ''});
  final Color color;
  final IconData? icon;
  final String name;

  @override
  Widget build(BuildContext context) => _Face(
        color: color,
        child: icon != null
            ? Icon(icon, color: Colors.white, size: 26)
            : Text(name.isEmpty ? '?' : name[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
      );
}

class XFace extends StatelessWidget {
  const XFace({super.key});

  @override
  Widget build(BuildContext context) => _Face(
        color: const Color(0xFF000000),
        child: CustomPaint(size: const Size(22, 22), painter: _XMarkPainter()),
      );
}

/// The X mark: one heavy and one light diagonal stroke.
class _XMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final heavy = Paint()
      ..color = Colors.white
      ..strokeWidth = size.width * 0.17
      ..strokeCap = StrokeCap.butt;
    final light = Paint()
      ..color = Colors.white
      ..strokeWidth = size.width * 0.07
      ..strokeCap = StrokeCap.butt;
    canvas.drawLine(Offset(size.width * 0.04, size.height * 0.02), Offset(size.width * 0.96, size.height * 0.98), heavy);
    canvas.drawLine(Offset(size.width * 0.96, size.height * 0.02), Offset(size.width * 0.04, size.height * 0.98), light);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class TikTokFace extends StatelessWidget {
  const TikTokFace({super.key});

  @override
  Widget build(BuildContext context) => _Face(
        color: const Color(0xFF010101),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Transform.translate(
              offset: const Offset(-1.6, 1.2),
              child: const Icon(Icons.music_note_rounded, color: Color(0xFF25F4EE), size: 28),
            ),
            Transform.translate(
              offset: const Offset(1.6, -1.0),
              child: const Icon(Icons.music_note_rounded, color: Color(0xFFFE2C55), size: 28),
            ),
            const Icon(Icons.music_note_rounded, color: Colors.white, size: 28),
          ],
        ),
      );
}

class WhatsAppFace extends StatelessWidget {
  const WhatsAppFace({super.key});

  @override
  Widget build(BuildContext context) => const _Face(
        color: Color(0xFF25D366),
        child: Icon(Icons.call_rounded, color: Colors.white, size: 26),
      );
}

class TelegramFace extends StatelessWidget {
  const TelegramFace({super.key});

  @override
  Widget build(BuildContext context) => const _Face(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF37AEE2), Color(0xFF1E96C8)]),
        child: Padding(
          padding: EdgeInsets.only(left: 3, bottom: 2),
          child: Icon(Icons.send_rounded, color: Colors.white, size: 25),
        ),
      );
}

class PinterestFace extends StatelessWidget {
  const PinterestFace({super.key});

  @override
  Widget build(BuildContext context) => const _Face(
        color: Color(0xFFE60023),
        child: Text('P', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900, height: 1.1)),
      );
}

class LinkedInFace extends StatelessWidget {
  const LinkedInFace({super.key});

  @override
  Widget build(BuildContext context) => const _Face(
        color: Color(0xFF0A66C2),
        child: Text('in', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, height: 1.1, letterSpacing: -0.5)),
      );
}
