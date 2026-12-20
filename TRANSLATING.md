# Translating f.Tintia

f.Tintia uses Flutter's `gen_l10n` with ARB files. All app strings live in `lib/l10n/app_en.arb` (English source) and translations are managed on Weblate.

## Style rules (important)

- **Write everything in lowercase**, including the first letter of every string and every sentence.
- The only exceptions are:
  - the app name: `f.Tintia`
  - the license name: `GNU GPL v3.0`
  - proper nouns such as `Android`
  - color format acronyms: `HEX`, `RGB`, `HSV`, `HSL`
- Keep placeholders such as `{value}`, `{label}`, `{count}`, `{appName}` exactly as they appear in the source.
- Do not translate: the app name `f.Tintia`, format labels `HEX`/`RGB`/`HSV`/`HSL`, and the legal line `(c) Flakesoft 2026 • GNU GPL v3.0`. These are intentionally kept out of the ARB files (or passed as placeholders).
- Every string's description in `app_en.arb` starts with this warning so it is shown in Weblate next to the string.

## Weblate component setup

Create a project for f.Tintia on Hosted Weblate (or your own Weblate instance) and add a single component with these settings:

| Setting | Value |
| --- | --- |
| Version control system | GitHub (`https://github.com/Flakesoft/f.Tintia`) |
| Repository branch | `main` |
| File format | `ARB file` |
| File mask | `lib/l10n/app_*.arb` |
| Monolingual base language file | `lib/l10n/app_en.arb` |
| Source language | English (`en`) |
| Template for new translations | leave empty |
| License | GNU General Public License v3.0 |
| Translation instructions | paste the style rules above |
| Edit base file | restricted to maintainers |

Recommended settings:

- Enable **Translation instructions** and **Glossary** on the component.
- Restrict editing of the base (`app_en.arb`) file so translators only change translations.
- Use Weblate's review workflow ("unreviewed translations" need review) before merging.
- Allow Weblate to push directly to `main` (or open pull requests if you prefer review).
- Weblate automatically creates `lib/l10n/app_<language>.arb` files. The app's language picker reads `AppLocalizations.supportedLocales`, so new languages appear in Settings → App language after a rebuild without code changes.
- If you want a nicer language name in the picker instead of the language tag (for example `de`), add the native name to `_localeLabel` in `lib/screens/settings_screen.dart` (currently `English` only).
- Translations should be merged back to `main`; the `Localization` GitHub workflow runs `flutter pub get`, `flutter gen-l10n` and `flutter analyze` on ARB changes to catch broken placeholders or ICU syntax.

## Adding a language manually (for testing)

1. Create `lib/l10n/app_<language>.arb` with translated keys.
2. Run:

   ```sh
   flutter pub get
   flutter gen-l10n
   flutter analyze
   ```

3. The language appears in Settings → App language.

## File format notes

- Source file: `lib/l10n/app_en.arb` (English, contains `@key` metadata with descriptions and placeholders).
- Translation files: `lib/l10n/app_<locale>.arb` (for example `app_de.arb`, `app_hr.arb`), UTF-8, LF line endings (see `.gitattributes`).
- Strings with counts have separate singular and plural keys (`...One` and `...Many`) instead of ICU plural syntax, so each string is plain text with optional `{count}` placeholders where needed.

- Generated Dart files (`lib/l10n/app_localizations*.dart`) are ignored by git and created by `flutter gen-l10n`.
