# translit_search

[![pub package](https://img.shields.io/pub/v/translit_search.svg)](https://pub.dev/packages/translit_search)
[![ci](https://github.com/flex1ord/translit_search/actions/workflows/ci.yml/badge.svg)](https://github.com/flex1ord/translit_search/actions/workflows/ci.yml)

Search for contact lists and pickers where names are written in Cyrillic and logins in Latin.

- «Михаил» finds `mikhail` and `mihail`, `tsvetkov` finds «Цветков», `xenia` finds «Ксения», and the other way round.
- A query typed in the wrong keyboard layout matches too: `cfif` finds «Саша».
- Results stay put while typing: `mik` already finds «Михаил», before `kh` is complete.
- Each match has a kind for ranking and a range in the original text for highlighting.
- Pure Dart, no dependencies.

## Usage

```dart
import 'package:translit_search/translit_search.dart';

final keys = [for (final name in names) SearchKey(name)]; // once per list

final query = SearchQuery(input); // once per keystroke
final hits = [
  for (final key in keys)
    if (query.match(key) case final m?) (key.text, m),
]..sort((a, b) => b.$2.kind.compareTo(a.$2.kind));
```

`match.kind` is `prefix` (the text starts with the query), `wordPrefix` (a word inside it does: `petrov` in `ivan_petrov`) or `substring`. `match.start` and `match.end` point into the original text: `mikh` in «Михаил» covers «Мих».

For a one-off check: `translitMatch('mikh', 'Михаил')`. To fix the layout of a string: `swapKeyboardLayout('ghbdtn') == 'привет'`.

## How it works

The query and the text are reduced to a lowercase Latin key. Cyrillic is transliterated (Russian, plus і ї є ґ ў), then spellings that differ between romanization systems are folded into one:

| Key | From |
|---|---|
| `sh` | ш, щ, `sh`, `sch`, `shch` |
| `h` | х, `h`, `kh` |
| `c` | ц, `c`, `ts` |
| `ks` | `x`, `ks` |
| `v` | `v`, `w` |
| `i` | и, й, ы, `i`, `y`, `j`; runs like `iy` collapse to one |

«Юлия», `yulia`, `julia` and `iuliia` all become `iulia`. If the query ends in the middle of a digraph (`mik`, `t`, `shc`), the completed spelling is tried as well. With `fixLayout` (on by default), the query retyped in the other layout is tried too.

Transliteration packages such as [iuliia](https://pub.dev/packages/iuliia) convert text to one standard, which is not enough for search: `mikhail` and `mihail` are both common, and both have to meet «Михаил».

## Performance

10,000 contacts with a name and a login (20,000 keys), AOT-compiled, on a 1.8 GHz Xeon E5-2630L v4 VM:

| | ms |
|---|---|
| Build all `SearchKey`s | 167 |
| One keystroke: normalize the query, match, sort | 11.5–12.5 |
| Plain `toLowerCase().contains`, for comparison | 4 |

A query is checked in a few variants (as typed, with a completed digraph, in the other layout), so a keystroke costs about three plain `contains`. For lists this size, build the keys once, off the UI isolate. Run it yourself: `dart run benchmark/search_benchmark.dart`.

## Limitations

- Differences in letters rather than spelling don't match: «Александр» and `alexander`, «Пётр» and `pyotr`. Prefixes still do: `alex` finds «Александр».
- «Евгений» and `yevgeny` match only as a substring.
- Ukrainian г is transliterated as `g`, so «Ігор» doesn't find `ihor`.
- No typo tolerance.
