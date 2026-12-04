
import 'dart:async';

import 'package:flutter/material.dart';

import '../services/windows_catalog_sync_service.dart';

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
  bool _syncing = true;
  String? _statusMessage;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _synchronizeCatalog();
  }

  Future<void> _synchronizeCatalog() async {
    try {
      final result =
          await WindowsCatalogSyncService.instance.synchronize();

      if (!mounted) return;

      setState(() {
        _statusMessage = result == null
            ? 'Catalog is up to date.'
            : 'Catalog updated: ${result.added} added, '
                '${result.updated} updated, '
                '${result.deleted} deleted.';
      });
    } catch (error) {
      debugPrint('Catalog synchronization failed: $error');

      if (mounted) {
        setState(() {
          _statusMessage = 'Catalog update could not be applied.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _syncing = false);
        _startSplashTimer();
      }
    }
  }

  void _startSplashTimer() {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1800), () {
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
      child: _showSplash
          ? _SplashContent(
              key: const ValueKey('splash'),
              syncing: _syncing,
              message: _statusMessage,
            )
          : KeyedSubtree(
              key: const ValueKey('home'),
              child: widget.child,
            ),
    );
  }
}

class _SplashContent extends StatelessWidget {
  const _SplashContent({
    super.key,
    required this.syncing,
    required this.message,
  });

  final bool syncing;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1B29),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: Image.asset(
                    'assets/brand/aminbookhouse_splash.png',
                    fit: BoxFit.contain,
                    errorBuilder: (_, error, stackTrace) =>
                        const Icon(
                      Icons.image_not_supported_outlined,
                      color: Color(0xFFD4AF37),
                      size: 42,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (syncing)
                  const CircularProgressIndicator(
                    color: Color(0xFFD4AF37),
                  )
                else
                  Text(
                    message ?? 'Ready',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
