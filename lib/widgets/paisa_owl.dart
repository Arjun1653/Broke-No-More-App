import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/ai_service.dart';
import '../services/app_state.dart';

class PaisaOwl extends StatefulWidget {
  const PaisaOwl({super.key});

  @override
  State<PaisaOwl> createState() => PaisaOwlState();
}

class PaisaOwlState extends State<PaisaOwl> with TickerProviderStateMixin {
  late AnimationController _slideController;
  late AnimationController _bounceController;
  late AnimationController _idleController;
  late Animation<double> _bounceAnim;
  late Animation<double> _idleAnim;

  bool _isReacting = false;
  bool _loadingReaction = false;
  String _bubble = '';
  bool _showBubble = false;
  String _mood = 'happy';

  Timer? _bubbleTimer;
  Timer? _ambientTimer;
  Timer? _burstTimer;
  bool _inBurstMode = true;
  final _rng = Random();

  @override
  void initState() {
    super.initState();

    _slideController = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));

    _bounceController = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
    _bounceAnim = Tween<double>(begin: 0, end: -14).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.easeOut),
    );

    _idleController = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))
      ..repeat(reverse: true);
    _idleAnim = Tween<double>(begin: 0, end: 4).animate(
      CurvedAnimation(parent: _idleController, curve: Curves.easeInOut),
    );

    _startAmbientReactions();

    // After 2 minutes, switch from burst to normal mode
    _burstTimer = Timer(const Duration(minutes: 2), () {
      if (mounted) setState(() => _inBurstMode = false);
    });

    // First reaction after 5 seconds on launch
    Timer(const Duration(seconds: 5), () {
      if (mounted && !_isReacting) _triggerReaction('page_open');
    });
  }

  void _startAmbientReactions() {
    // Burst mode: every 25s with 80% chance = reacts ~every 30s
    // Normal mode: every 60s with 40% chance = reacts ~every 2.5min
    _ambientTimer = Timer.periodic(const Duration(seconds: 25), (_) {
      if (!mounted || _isReacting) return;
      final chance = _inBurstMode ? 0.80 : 0.40;
      final interval = _inBurstMode ? true : _rng.nextDouble() < chance;
      if (interval) _triggerReaction('page_open');
    });
  }

  Future<void> _triggerReaction(String action, {String? desc, String? cat, double? amount}) async {
    if (_loadingReaction || !mounted) return;

    setState(() {
      _isReacting = true;
      _loadingReaction = true;
      _showBubble = true;
      _bubble = '...';
    });

    _slideController.forward();
    _bounce();

    final state = context.read<AppState>();
    final ai = AiService.instance;

    String? reaction;
    if (ai.isConfigured) {
      reaction = await ai.mascotReaction(
        action: action,
        monthSpent: state.monthSpent,
        budget: state.budget,
        balance: state.totalBalance,
        description: desc,
        category: cat,
        amount: amount,
      );
    }

    reaction ??= _fallback(action, cat, amount, state);

    if (!mounted) return;
    setState(() {
      _bubble = reaction!;
      _loadingReaction = false;
      _updateMood(state);
    });

    _bubbleTimer?.cancel();
    _bubbleTimer = Timer(const Duration(seconds: 5), () {
      if (!mounted) return;
      _slideController.reverse().then((_) {
        if (mounted) setState(() { _isReacting = false; _showBubble = false; });
      });
    });
  }

  void _bounce() {
    _bounceController.forward().then((_) => _bounceController.reverse());
  }

  void _updateMood(AppState state) {
    final pct = state.budget > 0 ? state.monthSpent / state.budget : 0.0;
    final hour = DateTime.now().hour;
    if (hour >= 0 && hour < 5) _mood = 'night';
    else if (pct >= 1.0) _mood = 'danger';
    else if (pct >= 0.75) _mood = 'warn';
    else _mood = 'happy';
  }

  String _fallback(String action, String? cat, double? amount, AppState state) {
    final pct = state.budget > 0 ? state.monthSpent / state.budget : 0.0;
    if (action == 'income_added') return ['Paisa aaya! 🎉', 'Nice, ab mat udao!', 'Finally some green! 💚'][_rng.nextInt(3)];
    if (action == 'expense_added') {
      if (pct > 1.0) return 'Budget khatam bhai. 😬';
      if (pct > 0.8) return 'Careful, almost broke!';
      if (cat == 'Food') return ['Swiggy phir se? 🦉', 'Ghar ka khana try karo!'][_rng.nextInt(2)];
      if (cat == 'Shopping') return 'Shopping addiction level: expert. 🛍️';
      return 'Noted. Wallet cried a little.';
    }
    return ['Paisa track ho raha hai! 👀', 'Kharcha dekh raha hoon. 🦉', 'All good? Let\'s see...'][_rng.nextInt(3)];
  }

  void react(String action, {String? desc, String? cat, double? amount}) {
    _triggerReaction(action, desc: desc, cat: cat, amount: amount);
  }

  Color get _eyeColor {
    switch (_mood) {
      case 'danger': return const Color(0xFFFF4757);
      case 'warn':   return const Color(0xFFFFC94A);
      case 'night':  return const Color(0xFF9B59B6);
      default:       return const Color(0xFF36D9C4);
    }
  }

  @override
  void dispose() {
    _slideController.dispose();
    _bounceController.dispose();
    _idleController.dispose();
    _bubbleTimer?.cancel();
    _ambientTimer?.cancel();
    _burstTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.of(context).size.width;

    return AnimatedBuilder(
      animation: Listenable.merge([_slideController, _bounceAnim, _idleAnim]),
      builder: (_, __) {
        final cornerX = screenW - 64.0;
        const cornerY = 72.0;
        final centerX = screenW / 2 - 22.0;
        const centerY = 120.0;

        final t = CurvedAnimation(parent: _slideController, curve: Curves.easeInOutCubic).value;
        final currentX = cornerX + (centerX - cornerX) * t;
        final currentY = cornerY + (centerY - cornerY) * t + _bounceAnim.value;
        final idleBob = _isReacting ? 0.0 : _idleAnim.value;

        return Positioned(
          left: currentX,
          bottom: currentY + idleBob,
          child: GestureDetector(
            onTap: () => _triggerReaction('page_open'),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_showBubble)
                  AnimatedOpacity(
                    opacity: _showBubble ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A1A2E),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _eyeColor.withOpacity(0.5)),
                        boxShadow: [BoxShadow(color: _eyeColor.withOpacity(0.2), blurRadius: 12)],
                      ),
                      child: Text(
                        _bubble,
                        style: TextStyle(
                          fontSize: 12,
                          color: _loadingReaction ? const Color(0xFF6B6B88) : Colors.white,
                          height: 1.4,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                AnimatedScale(
                  scale: _isReacting ? 1.15 : 1.0,
                  duration: const Duration(milliseconds: 300),
                  child: CustomPaint(
                    size: const Size(44, 48),
                    painter: _OwlPainter(eyeColor: _eyeColor, mood: _mood),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OwlPainter extends CustomPainter {
  final Color eyeColor;
  final String mood;
  _OwlPainter({required this.eyeColor, required this.mood});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w*.1,h*.3,w*.8,h*.65), const Radius.circular(12)), Paint()..color = const Color(0xFF2A1F3D));
    canvas.drawCircle(Offset(w*.5,h*.28), w*.36, Paint()..color = const Color(0xFF352850));

    final earP = Paint()..color = const Color(0xFF352850);
    canvas.drawPath(Path()..moveTo(w*.18,h*.08)..lineTo(w*.08,0)..lineTo(w*.28,h*.12)..close(), earP);
    canvas.drawPath(Path()..moveTo(w*.82,h*.08)..lineTo(w*.92,0)..lineTo(w*.72,h*.12)..close(), earP);

    canvas.drawCircle(Offset(w*.35,h*.26), 9, Paint()..color = eyeColor.withOpacity(0.25));
    canvas.drawCircle(Offset(w*.65,h*.26), 9, Paint()..color = eyeColor.withOpacity(0.25));
    canvas.drawCircle(Offset(w*.35,h*.26), 7, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(w*.65,h*.26), 7, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(w*.35,h*.26), 4, Paint()..color = eyeColor);
    canvas.drawCircle(Offset(w*.65,h*.26), 4, Paint()..color = eyeColor);
    canvas.drawCircle(Offset(w*.37,h*.23), 1.5, Paint()..color = Colors.white.withOpacity(0.9));
    canvas.drawCircle(Offset(w*.67,h*.23), 1.5, Paint()..color = Colors.white.withOpacity(0.9));

    canvas.drawPath(Path()..moveTo(w*.42,h*.34)..lineTo(w*.5,mood=='danger'?h*.42:h*.38)..lineTo(w*.58,h*.34)..close(), Paint()..color = const Color(0xFFFFC94A));

    final wingP = Paint()..color = const Color(0xFF1A1030);
    canvas.drawPath(Path()..moveTo(w*.1,h*.45)..quadraticBezierTo(w*-.1,h*.65,w*.12,h*.8)..lineTo(w*.25,h*.55)..close(), wingP);
    canvas.drawPath(Path()..moveTo(w*.9,h*.45)..quadraticBezierTo(w*1.1,h*.65,w*.88,h*.8)..lineTo(w*.75,h*.55)..close(), wingP);

    final fP = Paint()..color = const Color(0xFFFFC94A)..strokeWidth=2..style=PaintingStyle.stroke;
    canvas.drawLine(Offset(w*.35,h*.95),Offset(w*.25,h),fP);
    canvas.drawLine(Offset(w*.35,h*.95),Offset(w*.35,h),fP);
    canvas.drawLine(Offset(w*.35,h*.95),Offset(w*.45,h),fP);
    canvas.drawLine(Offset(w*.65,h*.95),Offset(w*.55,h),fP);
    canvas.drawLine(Offset(w*.65,h*.95),Offset(w*.65,h),fP);
    canvas.drawLine(Offset(w*.65,h*.95),Offset(w*.75,h),fP);
  }

  @override
  bool shouldRepaint(_OwlPainter old) => old.eyeColor != eyeColor || old.mood != mood;
}
