import 'package:flutter/material.dart';

/// Honest empty state: the supplied bibliography currently contains book
/// editions only; no article records were provided for this section yet.
class ArticlesScreen extends StatelessWidget {
  const ArticlesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Articles')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.article_outlined, size: 58,
                  color: Theme.of(context).colorScheme.secondary),
              const SizedBox(height: 16),
              Text('Articles catalog', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              const Text(
                'No verified article records are included in the current bibliography source. '
                'This section is ready to display articles when their titles, authors, dates, '
                'languages and sources are added.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
