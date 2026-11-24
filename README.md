# Aminbookhouse

A multilingual digital bibliography of translated works.

## Current source baseline

Version: `0.1.15+16`  
Baseline: stable `0.1.10` source, extended without intentionally removing its existing catalog and read-only PDF behavior.

## Version 0.1.12 scope

- Preserve the existing 597 catalog records and the existing bibliographic source-page references.
- Display bibliographic field labels in the language of each edition where a translation is provided; use English as a safe fallback for labels not yet localized. Right-to-left direction is applied to Arabic, Persian, Urdu, Pashto and Kurdish records.
- Add an edition-specific, editable book summary (up to 5,000 characters, approximately one A4 page). The summary is stored locally in SQLite and remains independent for each translated edition.
- Add appearance settings with six selectable color palettes and a day/night switch. Preferences are saved on the device.
- Use the user-approved official Amin Publication logo artwork (`1000175512.png`) for the in-app brand logo and Android launcher icon; preserve its proportions.
- Preserve in-app read-only PDF viewing. No download, save or share controls are introduced.

## Catalog and cover accuracy

The current catalog contains 597 records extracted from the searchable portion of the supplied bibliography. The remaining 58 low-text/scanned pages are intentionally reserved for a later update. The reference bibliography states 607 titles overall; this release must not be described as a fully verified 607-record catalog.

The supplied bibliography includes embedded cover photographs on many entry pages. In this release, 567 of the 597 records reference a cover image extracted from the matching source page and associated by title-text and page-position matching. These references use 565 unique cover assets (some source images are intentionally shared by more than one record); 30 records remain without a confidently matched cover and keep the standard placeholder. Cover assets are PNG files with only the connected outer white background made transparent; white details inside the cover artwork and darker shadows are retained. No unrelated or fabricated covers are assigned. The 58 low-text/scanned pages are still reserved for a later update.

## PDF appearance limitation

The palette and day/night settings theme the app and its reading interface. They do not recolor the printed page content inside an embedded PDF; PDF pages retain their original appearance.

## Build

The GitHub Actions workflow expects exactly one `Aminbookhouse*.zip` archive in the repository root. It extracts the source, installs Flutter dependencies, generates Android launcher icons, runs `flutter analyze` and `flutter test`, then builds the release APK.

## Version 0.1.13 additions

- Show the live number of catalog search results, including zero results, directly below the search field.
- Add an Advanced Search screen with separate title, author, translator and editor fields. Multiple entered fields are combined to narrow results.
- Add a Countries section based only on verified publication-place values in the current seed catalog. The currently identifiable locations are Beirut (Lebanon), Najaf (Iraq) and Tehran (Iran); records without a publication place are not assigned to a country.
- Make Articles open a dedicated section with an explicit empty state. The supplied bibliography contains no verified article records, so no article entries are fabricated.
- Add nullable author and editor columns to the local edition schema. The supplied source does not currently provide these values, so searches for those fields will return results only after verified metadata is added.
- Prepare `assets/books/pdfs/` for sample PDFs. Existing bundled-asset PDF viewing remains in-app and read-only; actual sample files will be added and tested after they are supplied.
- Preserve the previous catalog, covers, themes, day/night mode, bibliographic labels, and existing summary behavior.


## Version 0.1.14 asset updates

- Replace the in-app brand logo and launcher-icon source with the user-approved official Amin Publication artwork (`1000175512.png`).
- Convert all 565 unique book-cover assets to PNG and update all 567 catalog cover references. Only near-white background pixels connected to the outer image boundary are made transparent; internal white artwork and darker shadows are retained. The 30 records without confidently matched covers continue to use the standard placeholder.
- Keep the previously working GitHub Extract and APK build workflow files unchanged.
- The separately approved Splash Screen image is intentionally deferred and is not added in this release, as requested.


## Version 0.1.15 brand and launcher fixes

- Remove the outer white matte from the official Amin Publication logo and save it as a tightly cropped transparent PNG; the logo artwork and lettering are retained.
- Rebuild the standard Android launcher icon as a deep-navy square with the official logo centered and without white margins.
- Add a transparent adaptive-icon foreground asset and point the Android launcher-icon generator to it, while keeping the existing deep-navy adaptive background.
- Keep the book-cover assets and both existing GitHub Actions workflow files unchanged.

## Search result exports

The catalog and Advanced Search result screens provide exactly three result actions: save the current filtered results as XLSX, save them as PDF, or print them. The export source is the same result list currently shown by the screen; the report includes the result count and available bibliographic fields. CSV export is not provided.

## Updating bibliography data (outside the app)

There is no in-app administration panel. Copy `templates/Aminbookhouse_Bibliography_Update_Template.xlsx` to the repository root and name the copy `bibliography_updates.xlsx`. Complete the `Bibliography` sheet using verified information, then push it to `main`. The `Import bibliography spreadsheet` workflow validates required fields, duplicate IDs, numeric fields and referenced local assets, then merges non-empty cells into `assets/data/catalog_seed.json` without deleting existing records or clearing values when cells are blank. The workflow commits the updated JSON back to the repository. Never place a GitHub token in the mobile app.

The spreadsheet is a data-entry template, not a source of truth for unsupported or unverified metadata. Stable `id` and `workId` values must be retained when editing an existing edition.


## Reports and launcher icon (0.1.20)

- Android launcher icon resources are generated during CI from the exact supplied `Amin Logo.png` asset copied to `assets/brand/app_icon.png` and `assets/brand/app_icon_foreground.png`.
- The in-app brand image uses the same official logo file. The splash screen is intentionally unchanged.
- Search exports include XLSX, PDF, and Print only. PDF and Print share the same report layout.
- Exported reports contain only the current filtered records and actual stored bibliographic values; blank metadata is left blank/omitted.
- XLSX includes readable column widths, wrapped cells, frozen heading rows, and filters.
