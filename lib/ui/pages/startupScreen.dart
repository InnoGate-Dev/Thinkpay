import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import '../../core/repository/userRepo.dart';
import '../../providers/profile_sync.dart';

/// DayOne – redesigned startup screen with video background loop and bottom fade.
class StartupScreen extends StatefulWidget {
  const StartupScreen({super.key});

  @override
  State<StartupScreen> createState() => _StartupScreenState();
}

// ── Palette ──────────────────────────────────────────────────────────────────
class _C {
  _C._();
  static const forestBottom = Color(0xFF0B2218);
  static const ivory = Color(0xFFF6F2E7);
  static const ivoryMuted = Color(0xFFB9CBBF);
  static const ink = Color(0xFF12281D);
  static const marigold = Color(0xFFF2B84B);
  static const line = Color(0x33F6F2E7);
}

class _StartupScreenState extends State<StartupScreen> {
  late final VideoPlayerController _controller;
  bool _isInitialized = false;
  bool _checkingSession = true;

  @override
  void initState() {
    super.initState();
    _checkSession();
    _controller = VideoPlayerController.asset('lib/assets/video/1125.mp4')
      ..initialize().then((_) {
        if (!mounted) return;
        _controller.setLooping(true);
        _controller.setVolume(0.0);
        _controller.play();
        setState(() {
          _isInitialized = true;
        });
      });
  }

  Future<void> _checkSession() async {
    final loggedIn = await UserRepository().isLoggedIn;
    if (!mounted) return;
    if (loggedIn) {
      Navigator.of(context).pushReplacementNamed('/home');
      ProfileSync.ensureLoaded();
      return;
    }
    setState(() => _checkingSession = false);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go(String route) {
    HapticFeedback.lightImpact();
    Navigator.of(context).pushNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingSession) {
      return const Scaffold(
        backgroundColor: _C.forestBottom,
        body: Center(
          child: CircularProgressIndicator(color: _C.marigold),
        ),
      );
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: _C.forestBottom,
      ),
      child: Scaffold(
        backgroundColor: _C.forestBottom,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Video background loop
            if (_isInitialized)
              SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _controller.value.size.width,
                    height: _controller.value.size.height,
                    child: VideoPlayer(_controller),
                  ),
                ),
              )
            else
              Container(color: _C.forestBottom),

            // Bottom gradient fade effect
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.2),
                      Colors.black.withValues(alpha: 0.75),
                      Colors.black.withValues(alpha: 0.95),
                    ],
                    stops: const [0.3, 0.55, 0.8, 1.0],
                  ),
                ),
              ),
            ),

            // Foreground UI content
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _Logo(),
                    const Spacer(),
                    Text(
                      'Money that grows\nwhen you do.',
                      style: TextStyle(fontFamily: 'FiraSans',
                        fontSize: 36,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.2,
                        color: _C.ivory,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Track spending, reach your goals, and get AI insights that help you improve a little every day.',
                      style: TextStyle(fontFamily: 'FiraSans',
                        fontSize: 15,
                        height: 1.5,
                        color: _C.ivoryMuted,
                      ),
                    ),
                    const SizedBox(height: 28),
                    _PrimaryButton(
                      label: 'Create account',
                      onPressed: () => _go('/onboarding'),
                    ),
                    const SizedBox(height: 12),
                    _SecondaryButton(
                      label: 'I already have an account',
                      onPressed: () => _go('/login'),
                    ),
                    const SizedBox(height: 16),
                    const _TrustLine(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Logo ─────────────────────────────────────────────────────────────────────
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'DayOne',
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _C.marigold,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(
              '1',
              style: TextStyle(fontFamily: 'FiraSans',
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: _C.ink,
                height: 1,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'DayOne',
            style: TextStyle(fontFamily: 'FiraSans',
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: _C.ivory,
            ),
          ),
        ],
      )
    );
  }
}

// ── Buttons ──────────────────────────────────────────────────────────────────
class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: _C.marigold,
          foregroundColor: _C.ink,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(fontFamily: 'FiraSans',
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  const _SecondaryButton({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: _C.ivory,
          side: const BorderSide(color: _C.line, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(fontFamily: 'FiraSans',
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

// ── Trust line ───────────────────────────────────────────────────────────────
class _TrustLine extends StatelessWidget {
  const _TrustLine();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.lock_outline_rounded,
            size: 14, color: _C.ivoryMuted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            'We only get what you add.',
            style: TextStyle(fontFamily: 'FiraSans',fontSize: 12, color: _C.ivoryMuted),
          ),
        ),
      ],
    );
  }
}
