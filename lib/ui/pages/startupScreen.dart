import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/repository/userRepo.dart';
import '../../providers/profile_sync.dart';

/// Antly – startup screen with an image carousel, synced copy and a pill CTA.
class StartupScreen extends StatefulWidget {
  const StartupScreen({super.key});

  @override
  State<StartupScreen> createState() => _StartupScreenState();
}

// ── Palette ──────────────────────────────────────────────────────────────────
class _C {
  _C._();
  static const bgTop = Color(0xFFEEEEF2);
  static const bgBottom = Color(0xFFFFFFFF);
  static const ink = Color(0xFF16130F);
  static const muted = Color(0xFF6E625A);
  static const orange = Color(0xFFE4631A);
  static const pill = Color(0xFFE9E6DB);
  static const dotIdle = Color(0xFFC8C5BC);
}

class _Slide {
  const _Slide({
    required this.image,
    required this.title,
    required this.body,
  });
  final String image;
  final String title;
  final String body;
}

// Replace the image paths with your own carousel artwork
// (and declare them in pubspec.yaml under `assets:`).
const _slides = <_Slide>[
  _Slide(
    image: 'lib/assets/images/1.png',
    title: 'Money Circles\nThat Move',
    body:
    'Share group goals, settle trips in one tap, and celebrate milestones in your feed.',
  ),
  _Slide(
    image: 'lib/assets/images/2.png',
    title: 'Spending,\nSorted Out',
    body:
    'Track every expense automatically and see exactly where your money goes.',
  ),
  _Slide(
    image: 'lib/assets/images/3.png',
    title: 'Insights That\nKeep You Moving',
    body:
    'Set goals and get AI insights that help you improve a little every day.',
  ),
];

class _StartupScreenState extends State<StartupScreen> {
  final PageController _pageController = PageController();
  Timer? _autoPlay;
  int _page = 0;
  bool _checkingSession = true;

  bool get _isLast => _page == _slides.length - 1;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final s in _slides) {
      precacheImage(AssetImage(s.image), context).catchError((_) {});
    }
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
    _startAutoPlay();
  }

  // ── Carousel auto-play ─────────────────────────────────────────────────────
  void _startAutoPlay() {
    _autoPlay?.cancel();
    _autoPlay = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_pageController.hasClients) return;
      final next = (_page + 1) % _slides.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _stopAutoPlay() => _autoPlay?.cancel();

  @override
  void dispose() {
    _autoPlay?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  // ── Actions ────────────────────────────────────────────────────────────────
  void _go(String route) {
    HapticFeedback.lightImpact();
    Navigator.of(context).pushNamed(route);
  }

  void _skip() {
    HapticFeedback.selectionClick();
    _startAutoPlay();
    _pageController.animateToPage(
      _slides.length - 1,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingSession) {
      return const Scaffold(
        backgroundColor: _C.bgBottom,
        body: Center(child: CircularProgressIndicator(color: _C.orange)),
      );
    }

    final slide = _slides[_page];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: _C.bgBottom,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: _C.bgBottom,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_C.bgTop, _C.bgBottom],
              stops: [0.0, 0.62],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // ── Image carousel (full bleed, fades into background) ─────────
              Column(
                children: [
                  Expanded(
                    child: Listener(
                      onPointerDown: (_) => _stopAutoPlay(),
                      onPointerUp: (_) => _startAutoPlay(),
                      onPointerCancel: (_) => _startAutoPlay(),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          PageView.builder(
                            controller: _pageController,
                            itemCount: _slides.length,
                            onPageChanged: (i) => setState(() => _page = i),
                            itemBuilder: (_, i) =>
                                _SlideImage(path: _slides[i].image),
                          ),
                          // Bottom fade so the image melts into the page.
                          const Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: 140,
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [Color(0x00FFFFFF), _C.bgBottom],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ── Dots + copy + CTA ──────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Dots(count: _slides.length, index: _page),
                        const SizedBox(height: 22),
                        SizedBox(
                          height: 136,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            switchInCurve: Curves.easeOut,
                            switchOutCurve: Curves.easeIn,
                            transitionBuilder: (child, anim) => FadeTransition(
                              opacity: anim,
                              child: child,
                            ),
                            layoutBuilder: (current, previous) => Stack(
                              alignment: Alignment.topLeft,
                              children: [...previous, if (current != null) current],
                            ),
                            child: _Copy(
                              key: ValueKey(_page),
                              title: slide.title,
                              body: slide.body,
                            ),
                          ),
                        ),
                        _GetStartedButton(
                          label: 'Get Started',
                          onPressed: () => _go('/onboarding'),
                        ),
                        const SizedBox(height: 10),
                        Center(
                          child: _LoginLink(onPressed: () => _go('/login')),
                        ),
                        SizedBox(
                          height: MediaQuery.of(context).padding.bottom + 4,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}


// ── Slide image ──────────────────────────────────────────────────────────────
class _SlideImage extends StatelessWidget {
  const _SlideImage({required this.path});
  final String path;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      path,
      fit: BoxFit.cover,
      alignment: Alignment.topCenter,
      errorBuilder: (_, __, ___) => const Center(
        child: Icon(Icons.image_outlined, size: 48, color: _C.dotIdle),
      ),
    );
  }
}

// ── Page dots ────────────────────────────────────────────────────────────────
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});
  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(count, (i) {
        final active = i == index;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.only(right: 6),
          width: active ? 24 : 6,
          height: 6,
          decoration: BoxDecoration(
            color: active ? _C.orange : _C.dotIdle,
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }),
    );
  }
}

// ── Headline + body ──────────────────────────────────────────────────────────
class _Copy extends StatelessWidget {
  const _Copy({super.key, required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'FiraSans',
            fontSize: 30,
            height: 1.12,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.9,
            color: _C.ink,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          body,
          style: const TextStyle(
            fontFamily: 'FiraSans',
            fontSize: 14,
            height: 1.5,
            color: _C.muted,
          ),
        ),
      ],
    );
  }
}

// ── "Get Started" pill button ────────────────────────────────────────────────
class _GetStartedButton extends StatelessWidget {
  const _GetStartedButton({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: _C.pill,
        borderRadius: BorderRadius.circular(40),
        child: InkWell(
          borderRadius: BorderRadius.circular(40),
          onTap: onPressed,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                const SizedBox(width: 8),
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: _C.orange,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_rounded,
                    size: 22,
                    color: Colors.white,
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontFamily: 'FiraSans',
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _C.ink,
                      ),
                    ),
                  ),
                ),
                const Icon(
                  Icons.keyboard_double_arrow_right_rounded,
                  size: 22,
                  color: _C.ink,
                ),
                const SizedBox(width: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Login link ───────────────────────────────────────────────────────────────
class _LoginLink extends StatelessWidget {
  const _LoginLink({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: _C.orange,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        minimumSize: const Size(0, 36),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text.rich(
        const TextSpan(
          text: 'Already have an account? ',
          style: TextStyle(color: _C.muted, fontWeight: FontWeight.w500),
          children: [
            TextSpan(
              text: 'Log in',
              style: TextStyle(color: _C.orange, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        style: const TextStyle(fontFamily: 'FiraSans', fontSize: 13),
      ),
    );
  }
}