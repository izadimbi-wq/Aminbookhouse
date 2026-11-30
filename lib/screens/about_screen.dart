import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String _title =
      'کتابشناسی آثار رهبر شهید آیت الله شهید سیدعلی خامنه‌ای';
  static const String _version = '0.1.27+28';
  static const String _lastUpdated = '2026-11-29';
  static const String _aminLogo = 'assets/brand/1000175512.png';
  static const String _instituteLogo =
      'assets/brand/enghelab_eslami_institute_logo.webp';
  static final Uri _website = Uri.parse('https://doran.khamenei.ir');
  static final Uri _telegram =
      Uri.parse('https://t.me/KhameneiWorldService/5911');

  Future<void> _openLink(BuildContext context, Uri uri) async {
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('امکان باز کردن پیوند وجود ندارد.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('باز کردن پیوند ناموفق بود.')),
        );
      }
    }
  }

  Widget _logo(String path, String label, BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 112,
            child: Image.asset(
              path,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Icon(
                Icons.account_balance_outlined,
                size: 64,
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('درباره برنامه')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 12),
            Text(
              _title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                height: 1.9,
              ),
            ),
            const SizedBox(height: 28),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _logo(_aminLogo, 'Amin Publication', context),
                const SizedBox(width: 18),
                _logo(_instituteLogo, 'مؤسسه انقلاب اسلامی', context),
              ],
            ),
            const SizedBox(height: 28),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.language),
                    title: const Text('وب‌سایت'),
                    subtitle: const Text('doran.khamenei.ir'),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () => _openLink(context, _website),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.send_outlined),
                    title: const Text('کانال تلگرام'),
                    subtitle: const Text('Khamenei World Service'),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () => _openLink(context, _telegram),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Column(
                  children: [
                    _infoRow('نسخه برنامه', _version),
                    const Divider(height: 20),
                    _infoRow('آخرین به‌روزرسانی', _lastUpdated),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
            const Center(
              child: Text(
                '۲۰۲۶-۲۰۲۱',
                textDirection: TextDirection.ltr,
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 12),
        Text(value, textDirection: TextDirection.ltr),
      ],
    );
  }
}
