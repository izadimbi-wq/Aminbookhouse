# Aminbookhouse

A multilingual digital bibliography of translated works.

## Current source baseline

Version: `0.1.12+13`  
Baseline: stable `0.1.10` source, extended without intentionally removing its existing catalog and read-only PDF behavior.

## Version 0.1.12 scope

- Preserve the existing 597 catalog records and the existing bibliographic source-page references.
- Display bibliographic field labels in the language of each edition where a translation is provided; use English as a safe fallback for labels not yet localized. Right-to-left direction is applied to Arabic, Persian, Urdu, Pashto and Kurdish records.
- Add an edition-specific, editable book summary (up to 5,000 characters, approximately one A4 page). The summary is stored locally in SQLite and remains independent for each translated edition.
- Add appearance settings with six selectable color palettes and a day/night switch. Preferences are saved on the device.
- Regenerate Android launcher icons from the official Amin Publication artwork and verify the Android manifest points to the generated launcher icon.
- Preserve in-app read-only PDF viewing. No download, save or share controls are introduced.

## Catalog and cover accuracy

The current catalog contains 597 records extracted from the searchable portion of the supplied bibliography. The remaining 58 low-text/scanned pages are intentionally reserved for a later update. The reference bibliography states 607 titles overall; this release must not be described as a fully verified 607-record catalog.

The supplied bibliography includes embedded cover photographs on many entry pages. In this release, 567 of the 597 records have a cover image extracted from the matching source page and associated by title-text and page-position matching; 30 records remain without a confidently matched cover and keep the standard placeholder. No unrelated or fabricated covers are assigned. The 58 low-text/scanned pages are still reserved for a later update.

## PDF appearance limitation

The palette and day/night settings theme the app and its reading interface. They do not recolor the printed page content inside an embedded PDF; PDF pages retain their original appearance.

## Build

The GitHub Actions workflow expects exactly one `Aminbookhouse*.zip` archive in the repository root. It extracts the source, installs Flutter dependencies, generates Android launcher icons, runs `flutter analyze` and `flutter test`, then builds the release APK.

## Version 0.1.12 additions

- Show the live number of catalog search results, including zero results, directly below the search field.
- Add an Advanced Search screen with separate title, author, translator and editor fields. Multiple entered fields are combined to narrow results.
- Add a Countries section based only on verified publication-place values in the current seed catalog. The currently identifiable locations are Beirut (Lebanon), Najaf (Iraq) and Tehran (Iran); records without a publication place are not assigned to a country.
- Make Articles open a dedicated section with an explicit empty state. The supplied bibliography contains no verified article records, so no article entries are fabricated.
- Add nullable author and editor columns to the local edition schema. The supplied source does not currently provide these values, so searches for those fields will return results only after verified metadata is added.
- Prepare `assets/books/pdfs/` for sample PDFs. Existing bundled-asset PDF viewing remains in-app and read-only; actual sample files will be added and tested after they are supplied.
- Preserve the previous catalog, covers, themes, day/night mode, bibliographic labels, and existing summary behavior.
