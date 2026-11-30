import 'dart:async';

import 'package:flutter/material.dart';

/// A lightweight opening screen. The existing home screen is passed in and
/// shown unchanged after the splash has faded out.
class AminbookhouseSplashScreen extends StatefulWidget {
  const AminbookhouseSplashScreen({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  State<AminbookhouseSplashScreen> createState() =>
      _AminbookhouseSplashScreenState();
}

class _AminbookhouseSplashScreenState
    extends State<AminbookhouseSplashScreen> {
  bool _showSplash = true;
  Timer? _timer;

  static const Color _navy = Color(0xFF0F1B29);
  static const String _photo = 'assets/brand/1000179253.jpg';
  static const String _logo = 'assets/brand/amin_publication_logo.png';

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) {
        setState(() => _showSplash = false);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 650),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: _showSplash
          ? const _SplashContent(key: ValueKey('aminbookhouse-splash'))
          : KeyedSubtree(
              key: const ValueKey('aminbookhouse-home'),
              child: widget.child,
            ),
    );
  }
}

class _SplashContent extends StatelessWidget {
  const _SplashContent({super.key});

  static const Color _navy = Color(0xFF0F1B29);
  static const String _photo = 'assets/brand/1000179253.jpg';
  static const String _logo = 'assets/brand/amin_publication_logo.png';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 700;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
              child: Column(
                children: [
                  Expanded(
                    flex: compact ? 6 : 7,
                    child: Center(
                      child: Image.asset(
                        _photo,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.high,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.menu_book_rounded,
                          color: Color(0xFFD4AF37),
                          size: 72,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Image.asset(
                    _logo,
                    height: compact ? 54 : 66,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.auto_stories_rounded,
                      color: Color(0xFF40E0D0),
                      size: 48,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Aminbookhouse',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Digital Bibliography Library',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFFE2C77B),
                      fontSize: 14,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const Spacer(flex: 1),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
