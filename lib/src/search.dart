import 'dart:typed_data';

import 'layout.dart';
import 'normalize.dart';

/// How a query matched a text, from weakest to strongest.
enum MatchKind implements Comparable<MatchKind> {
  /// The query is found inside a word.
  substring,

  /// A word of the text starts with the query.
  wordPrefix,

  /// The text starts with the query.
  prefix;

  @override
  int compareTo(MatchKind other) => index - other.index;
}

/// Where and how a query matched a text.
final class TranslitMatch {
  /// A match of [kind] covering `text.substring(start, end)`.
  const TranslitMatch(this.kind, this.start, this.end);

  /// How the query matched.
  final MatchKind kind;

  /// Start of the matched range in the original text, in UTF-16 code units.
  final int start;

  /// End of the matched range in the original text, exclusive.
  final int end;

  @override
  bool operator ==(Object other) =>
      other is TranslitMatch &&
      other.kind == kind &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(kind, start, end);

  @override
  String toString() => 'TranslitMatch(${kind.name}, $start, $end)';
}

/// A text prepared for matching. Build it once per item and reuse it for
/// every query.
final class SearchKey {
  /// Normalizes [text].
  factory SearchKey(String text) {
    final units = fold(transliterate(text));
    return SearchKey._(
      text,
      units.key,
      Int32List.fromList(units.starts),
      Int32List.fromList(units.ends),
    );
  }

  SearchKey._(this.text, this._key, this._starts, this._ends);

  /// The original text.
  final String text;

  final String _key;
  final Int32List _starts;
  final Int32List _ends;

  TranslitMatch? _find(String query) {
    if (_key.startsWith(query)) {
      return _match(MatchKind.prefix, 0, query.length);
    }
    for (var i = 1; i <= _key.length - query.length; i++) {
      if (!isWordChar(_key.codeUnitAt(i - 1)) &&
          isWordChar(_key.codeUnitAt(i)) &&
          _key.startsWith(query, i)) {
        return _match(MatchKind.wordPrefix, i, query.length);
      }
    }
    final i = _key.indexOf(query);
    return i < 0 ? null : _match(MatchKind.substring, i, query.length);
  }

  TranslitMatch _match(MatchKind kind, int i, int length) =>
      TranslitMatch(kind, _starts[i], _ends[i + length - 1]);
}

/// A typed query, normalized once and matched against many [SearchKey]s.
final class SearchQuery {
  /// Normalizes [query]. With [fixLayout], a query typed in the wrong
  /// keyboard layout matches too: `cfif` finds «Саша».
  SearchQuery(String query, {bool fixLayout = true})
      : _keys = _keysOf(query.trim(), fixLayout);

  final List<String> _keys;

  /// Whether the query is blank and matches nothing.
  bool get isEmpty => _keys.isEmpty;

  /// The best match of this query in [key], or null.
  TranslitMatch? match(SearchKey key) {
    TranslitMatch? best;
    for (final q in _keys) {
      final m = key._find(q);
      if (m == null || (best != null && m.kind.index <= best.kind.index)) {
        continue;
      }
      best = m;
      if (m.kind == MatchKind.prefix) break;
    }
    return best;
  }

  static List<String> _keysOf(String query, bool fixLayout) {
    if (query.isEmpty) return const [];
    return {
      ...queryKeys(query),
      if (fixLayout) ...queryKeys(swapKeyboardLayout(query)),
    }.where((k) => k.isNotEmpty).toList();
  }
}

/// Matches [query] against [text] once. To filter a list, build the
/// [SearchQuery] and the [SearchKey]s once and reuse them.
TranslitMatch? translitMatch(
  String query,
  String text, {
  bool fixLayout = true,
}) =>
    SearchQuery(query, fixLayout: fixLayout).match(SearchKey(text));
