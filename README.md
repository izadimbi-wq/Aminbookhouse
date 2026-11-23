# Aminbookhouse

A multilingual digital bibliography of translated works.

## Version 0.1.8 — Branding and cover-image support

- Restored the approved Amin Publication logo from the project branding reference and use it in the home screen.
- Added a branded Android launcher icon generated from the same logo during CI.
- Added per-edition `coverImagePath` metadata, database migration, and cover display in catalog rows and book details.
- When a verified cover is unavailable, the UI shows a consistent neutral placeholder; no unrelated or invented book cover is substituted.

## Version 0.1.7 — Local catalog foundation

- Added a normalized SQLite catalog with separate `works`, `editions`, and `languages` tables.
- A single original work can have multiple translated editions, publishers, publication places, and years.
- Added catalog browsing, text search, and language filtering.
- Added an initial structured seed batch of 27 Arabic edition records from the supplied bibliography PDF. This is an initial batch, not the complete 607-title bibliography; remaining records will be extracted, checked against the source pages, and imported in batches.
- Missing bibliographic fields remain null rather than being guessed.
- PDF files remain separate from metadata. The current records have no attached PDFs; the read-only in-app PDF feature remains available for future attachments.
- Edition records include separate local asset and future remote PDF identifiers so delivery can move to a server later without changing the catalog model.

## Data source

*Bibliography of Translated Works of the Leader of the Islamic Revolution*, prepared by the International Deputy of the Islamic Revolution Cultural Research Institute, Islamic Revolution Publications, Esfand 1403 (March 2025). The source states that it contains 607 titles in 27 languages and notes that the bibliography may not be complete.

The current seed file is `assets/data/catalog_seed.json`. Each record carries the printed source page for review. Please do not treat the 27 seed records as the full catalog.

## Build

The Android workflow in `.github/workflows/android-build.yml` creates the Android platform folder when needed, runs `flutter pub get`, generates the branded launcher icon, runs `flutter analyze` and `flutter test`, and builds the release APK. The assistant environment used for this revision does not have Flutter/Dart installed, so those Flutter checks must be confirmed by the repository CI run.
