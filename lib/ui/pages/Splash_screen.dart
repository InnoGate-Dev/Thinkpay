import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import '../../core/repository/userRepo.dart';
import '../../providers/profile_sync.dart';

/// DayOne brand colors. Move these into your ThemeData / AppColors later
/// so the splash, startup and home screens all share one source of truth.
class _Brand {
  static const background = Color(0xFF0B0D0C);
  static const emerald = Color(0xFF2ECC8F);
  static const orange = Color(0xFFFF6B2C);
  static const text = Color(0xFFF5F7F6);
  static const textMuted = Color(0xFF8A948F);
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  final _userRepo = UserRepository();

  // Keep the splash on screen long enough for the animation to be seen,
  // but never longer than needed.
  static const _minDisplay = Duration(milliseconds: 1800);

  late final AnimationController _controller;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _glow;
  late final Animation<double> _wordmarkFade;
  late final Animation<Offset> _wordmarkSlide;
  late final Animation<double> _taglineFade;
  late final Animation<double> _loaderFade;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _logoFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.4, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOutBack),
      ),
    );
    _glow = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.1, 0.7, curve: Curves.easeOut),
    );
    _wordmarkFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.35, 0.75, curve: Curves.easeOut),
    );
    _wordmarkSlide =
        Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.35, 0.8, curve: Curves.easeOutCubic),
          ),
        );
    _taglineFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.6, 1.0, curve: Curves.easeOut),
    );
    _loaderFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.7, 1.0, curve: Curves.easeOut),
    );

    // Hide the native splash on the first Flutter frame. Set the native
    // splash background to #0B0D0C too (see notes) so there is no white flash.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FlutterNativeSplash.remove();
      if (MediaQuery.of(context).disableAnimations) {
        _controller.value = 1.0; // respect "reduce motion"
      } else {
        _controller.forward();
      }
    });

    _checkAuthAndNavigate();
  }

  Future<void> _checkAuthAndNavigate() async {
    // Resolve the local session and the minimum display time together, so the
    // animation can finish without delaying startup any more than necessary.
    // Network/profile refresh still happens after navigation.
    final results = await Future.wait<dynamic>([
      _userRepo.isLoggedIn,
      Future<void>.delayed(_minDisplay),
    ]);
    final loggedIn = results.first as bool;
    if (!mounted) return;

    if (loggedIn) {
      Navigator.of(context).pushReplacementNamed('/home');
      // Load profile preferences in the background. The dashboard can render
      // immediately, then update when the profile arrives.
      ProfileSync.ensureLoaded();
    } else {
      Navigator.of(context).pushReplacementNamed('/startup');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _Brand.background,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 5),
            _buildLogo(),
            const SizedBox(height: 28),
            _buildWordmark(),
            const SizedBox(height: 10),
            _buildTagline(),
            const Spacer(flex: 4),
            _buildLoader(),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            // Soft emerald glow behind the logo.
            Opacity(
              opacity: _glow.value * 0.9,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _Brand.emerald.withOpacity(0.22),
                      _Brand.emerald.withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
            Opacity(
              opacity: _logoFade.value,
              child: Transform.scale(scale: _logoScale.value, child: child),
            ),
          ],
        );
      },
      child: Semantics(
        label: 'DayOne logo',
        child: Image.asset(
          'lib/assets/logo.png',
          width: 112,
          height: 112,
          errorBuilder: (_, __, ___) => const Icon(
            Icons.trending_up_rounded,
            size: 96,
            color: _Brand.emerald,
          ),
        ),
      ),
    );
  }

  Widget _buildWordmark() {
    return FadeTransition(
      opacity: _wordmarkFade,
      child: SlideTransition(
        position: _wordmarkSlide,
        child: RichText(
          text: const TextSpan(
            style: TextStyle(
              fontSize: 38,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              height: 1.1,
            ),
            children: [
              TextSpan(text: 'Day', style: TextStyle(color: _Brand.text)),
              TextSpan(text: 'One', style: TextStyle(color: _Brand.emerald)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTagline() {
    return FadeTransition(
      opacity: _taglineFade,
      child: const Text(
        'EVERY DAY, A BIT BETTER',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          letterSpacing: 3,
          color: _Brand.textMuted,
        ),
      ),
    );
  }

  Widget _buildLoader() {
    return FadeTransition(
      opacity: _loaderFade,
      child: SizedBox(
        width: 40,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: const LinearProgressIndicator(
            minHeight: 3,
            backgroundColor: Color(0xFF161B18),
            valueColor: AlwaysStoppedAnimation<Color>(_Brand.orange),
          ),
        ),
      ),
    );
  }
}