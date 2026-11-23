import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import 'catalog_screen.dart';

class CountriesScreen extends StatelessWidget {
  const CountriesScreen({super.key});

  String _countryForPlace(String place) {
    switch (place.trim().toLowerCase()) {
      case 'beirut':
        return 'Lebanon';
      case 'najaf':
        return 'Iraq';
      case 'tehran':
        return 'Iran';
      default:
        return place;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Countries')),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: CatalogDatabase.instance.getPublicationPlaces(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text('Country information could not be loaded.'));
          }
          final places = snapshot.data ?? const <Map<String, Object?>>[];
          if (places.isEmpty) {
            return const Center(child: Text('No publication-country information is available yet.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: places.length + 1,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              if (index == 0) {
                return const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Countries are identified from recorded publication locations. Only 14 of the 597 catalog records currently include a publication place; the others remain unassigned.',
                  ),
                );
              }
              final row = places[index - 1];
              final place = row['place'] as String;
              final country = _countryForPlace(place);
              final editions = row['edition_count'] as int;
              final languages = row['language_count'] as int;
              return Card(
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.public)),
                  title: Text(country),
                  subtitle: Text('$place · $editions ${editions == 1 ? 'edition' : 'editions'} · $languages ${languages == 1 ? 'language' : 'languages'}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => CatalogScreen(initialPublicationPlace: place),
                  )),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
