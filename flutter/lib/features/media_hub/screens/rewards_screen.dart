import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youpeak/features/media_hub/providers/media_hub_providers.dart';
import 'package:youpeak/features/media_hub/screens/browser_screen.dart';
import 'package:youpeak/features/media_hub/widgets/hub_common.dart';

/// Mini-games & rewards: spin wheel, daily check-in and game sites.
/// Points here are local to the hub (no server).
class RewardsScreen extends ConsumerStatefulWidget {
  const RewardsScreen({super.key});

  @override
  ConsumerState<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends ConsumerState<RewardsScreen> with SingleTickerProviderStateMixin {
  static const _prizes = [5, 10, 20, 5, 50, 10, 15, 25];
  late final AnimationController _spin = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200));
  final _random = math.Random();
  double _from = 0;
  double _to = 0;
  int _spinsLeft = 3;
  int? _won;
  final List<bool> _checkedIn = [true, true, true, false, false, false, false];

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  Future<void> _doSpin() async {
    if (_spin.isAnimating || _spinsLeft == 0) return;
    final index = _random.nextInt(_prizes.length);
    final seg = 2 * math.pi / _prizes.length;
    const turn = 2 * math.pi;
    final current = _to;
    _from = current;
    // Final rotation must satisfy R ≡ -(index + 0.5)·seg (mod 2π) so the
    // centre of segment [index] ends under the top pointer; add 5+ full turns.
    final landing = (-(index + 0.5) * seg) % turn;
    _to = current + turn * (5 + _random.nextInt(2)) + ((landing - current) % turn);
    setState(() {
      _spinsLeft--;
      _won = null;
    });
    await _spin.forward(from: 0);
    if (!mounted) return;
    ref.read(rewardPointsProvider.notifier).add(_prizes[index]);
    setState(() => _won = _prizes[index]);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final points = ref.watch(rewardPointsProvider);
    final today = _checkedIn.indexOf(false);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Games & Rewards')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(gradient: LinearGradient(colors: [cs.primary, cs.secondary]), borderRadius: BorderRadius.circular(20)),
          child: Row(children: [
            Icon(Icons.stars_rounded, color: cs.tertiary, size: 40),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Your points', style: TextStyle(color: cs.onPrimary.withValues(alpha: 0.85), fontSize: 13)),
                Text('$points', style: TextStyle(color: cs.onPrimary, fontSize: 30, fontWeight: FontWeight.w900)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 22),
        Text('Daily check-in', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: cs.onSurface)),
        const SizedBox(height: 10),
        Row(children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: GestureDetector(
                  onTap: i == today
                      ? () {
                          setState(() => _checkedIn[i] = true);
                          ref.read(rewardPointsProvider.notifier).add(10);
                          showHubSnack(context, 'Checked in · +10 points', icon: Icons.check_circle_rounded);
                        }
                      : null,
                  child: Container(
                    height: 64,
                    decoration: BoxDecoration(
                      color: _checkedIn[i] ? cs.primary : (i == today ? cs.primaryContainer : cs.surface),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: i == today ? cs.primary : cs.outlineVariant, width: i == today ? 1.6 : 1),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text('D${i + 1}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _checkedIn[i] ? cs.onPrimary : cs.onSurfaceVariant)),
                      const SizedBox(height: 4),
                      Icon(_checkedIn[i] ? Icons.check_rounded : Icons.add_rounded, size: 20, color: _checkedIn[i] ? cs.onPrimary : (i == today ? cs.primary : cs.onSurfaceVariant)),
                    ]),
                  ),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 26),
        Text('Lucky spin', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: cs.onSurface)),
        const SizedBox(height: 14),
        Center(
          child: SizedBox(
            width: 260,
            height: 280,
            child: Stack(alignment: Alignment.topCenter, children: [
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: AnimatedBuilder(
                  animation: _spin,
                  builder: (_, __) {
                    final angle = _from + (_to - _from) * Curves.easeOutCubic.transform(_spin.value);
                    return Transform.rotate(angle: angle, child: CustomPaint(size: const Size(260, 260), painter: _WheelPainter(prizes: _prizes, colors: [cs.primary, cs.tertiary, cs.secondary, cs.primaryContainer], textColors: [cs.onPrimary, cs.onTertiary, cs.onSecondary, cs.onPrimaryContainer])));
                  },
                ),
              ),
              Icon(Icons.arrow_drop_down_rounded, size: 46, color: cs.onSurface),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        if (_won != null) Center(child: Text('You won +$_won points! 🎉', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: cs.primary))),
        const SizedBox(height: 10),
        SizedBox(
          height: 50,
          child: FilledButton.icon(
            onPressed: _spinsLeft == 0 ? null : _doSpin,
            icon: const Icon(Icons.casino_rounded),
            label: Text(_spinsLeft == 0 ? 'No spins left today' : 'Spin  ·  $_spinsLeft left'),
          ),
        ),
        const SizedBox(height: 26),
        Text('Play games', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: cs.onSurface)),
        const SizedBox(height: 10),
        for (final g in const [('CrazyGames', 'https://www.crazygames.com', Icons.sports_esports_rounded), ('Poki', 'https://poki.com', Icons.extension_rounded)])
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: Container(width: 42, height: 42, decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(12)), child: Icon(g.$3, color: cs.onPrimaryContainer)),
              title: Text(g.$1, style: TextStyle(fontWeight: FontWeight.w700, color: cs.onSurface)),
              subtitle: Text('Free browser games', style: TextStyle(color: cs.onSurfaceVariant)),
              trailing: Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
              onTap: () => pushHub(context, SearchAndBrowserScreen(initialInput: g.$2)),
            ),
          ),
      ]),
    );
  }
}

class _WheelPainter extends CustomPainter {
  _WheelPainter({required this.prizes, required this.colors, required this.textColors});
  final List<int> prizes;
  final List<Color> colors;
  final List<Color> textColors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    final seg = 2 * math.pi / prizes.length;
    final rect = Rect.fromCircle(center: center, radius: radius);

    for (var i = 0; i < prizes.length; i++) {
      final start = -math.pi / 2 + i * seg;
      canvas.drawArc(rect, start, seg, true, Paint()..color = colors[i % colors.length]);
      canvas.drawArc(rect, start, seg, true, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = Colors.white.withValues(alpha: 0.6));

      final tp = TextPainter(
        text: TextSpan(text: '${prizes[i]}', style: TextStyle(color: textColors[i % textColors.length], fontSize: 20, fontWeight: FontWeight.w900)),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(start + seg / 2);
      canvas.translate(radius * 0.66, 0);
      canvas.rotate(math.pi / 2);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
    canvas.drawCircle(center, 20, Paint()..color = Colors.white);
    canvas.drawCircle(center, 20, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = colors[0]);
  }

  @override
  bool shouldRepaint(covariant _WheelPainter old) => old.colors != colors;
}
