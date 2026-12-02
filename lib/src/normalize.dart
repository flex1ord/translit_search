const _cyrillic = {
  'а': 'a',
  'б': 'b',
  'в': 'v',
  'г': 'g',
  'д': 'd',
  'е': 'e',
  'ё': 'e',
  'ж': 'zh',
  'з': 'z',
  'и': 'i',
  'й': 'y',
  'к': 'k',
  'л': 'l',
  'м': 'm',
  'н': 'n',
  'о': 'o',
  'п': 'p',
  'р': 'r',
  'с': 's',
  'т': 't',
  'у': 'u',
  'ф': 'f',
  'х': 'h',
  'ц': 'c',
  'ч': 'ch',
  'ш': 'sh',
  'щ': 'sh',
  'ъ': '',
  'ы': 'y',
  'ь': '',
  'э': 'e',
  'ю': 'yu',
  'я': 'ya',
  'і': 'i',
  'ї': 'yi',
  'є': 'ye',
  'ґ': 'g',
  'ў': 'u',
};

final _cyrillicCodes = {
  for (final MapEntry(:key, :value) in _cyrillic.entries)
    key.codeUnitAt(0): value.codeUnits,
};

// Latin spellings folded into one form. Longest first.
const _rules = [
  ('shch', 'sh'),
  ('sch', 'sh'),
  ('kh', 'h'),
  ('ts', 'c'),
  ('x', 'ks'),
  ('w', 'v'),
  ('y', 'i'),
  ('j', 'i'),
];

final _ruleFirst = List<bool>.generate(
  0x80,
  (c) => _rules.any((r) => r.$1.codeUnitAt(0) == c),
);

const _i = 0x69;

/// Normalized code units, each with the range of the source text it came from.
class Units {
  final codes = <int>[];
  final starts = <int>[];
  final ends = <int>[];

  int get length => codes.length;

  String get key => String.fromCharCodes(codes);

  void add(int code, int start, int end) {
    codes.add(code);
    starts.add(start);
    ends.add(end);
  }
}

Units transliterate(String text) {
  final out = Units();
  for (var i = 0; i < text.length; i++) {
    final c = lowerCase(text.codeUnitAt(i));
    final latin = c < 0x400 ? null : _cyrillicCodes[c];
    if (latin == null) {
      out.add(c, i, i + 1);
    } else {
      for (final l in latin) {
        out.add(l, i, i + 1);
      }
    }
  }
  return out;
}

Units fold(Units raw) {
  final out = Units();
  var i = 0;
  while (i < raw.length) {
    final rule = _ruleAt(raw.codes, i);
    if (rule == null) {
      _emit(out, raw.codes[i], raw.starts[i], raw.ends[i]);
      i++;
      continue;
    }
    final (from, to) = rule;
    final start = raw.starts[i];
    final end = raw.ends[i + from.length - 1];
    for (final c in to.codeUnits) {
      _emit(out, c, start, end);
    }
    i += from.length;
  }
  return out;
}

/// Keys for a typed query. When the query ends in the middle of a digraph,
/// the completed spelling is added: `mik` also looks for `mikh`.
Set<String> queryKeys(String query) {
  final raw = transliterate(query);
  final keys = {fold(raw).key};
  if (!_isAsciiLetter(lowerCase(query.codeUnitAt(query.length - 1)))) {
    return keys;
  }
  for (final (from, _) in _rules) {
    for (var k = 1; k < from.length; k++) {
      if (_hasAt(raw.codes, raw.length - k, from.substring(0, k))) {
        keys.add(fold(transliterate(query + from.substring(k))).key);
      }
    }
  }
  return keys;
}

bool isWordChar(int c) =>
    c >= 0x80 || _isAsciiLetter(c) || (c >= 0x30 && c <= 0x39);

int lowerCase(int c) {
  if (c < 0x80) return c >= 0x41 && c <= 0x5a ? c + 0x20 : c;
  if (c >= 0x410 && c <= 0x42f) return c + 0x20;
  if (c >= 0x400 && c <= 0x40f) return c + 0x50;
  if (c == 0x490) return 0x491;
  final lower = String.fromCharCode(c).toLowerCase();
  return lower.length == 1 ? lower.codeUnitAt(0) : c;
}

bool _isAsciiLetter(int c) => c >= 0x61 && c <= 0x7a;

// "iy", "ij", "iya" leave runs of "i": collapse them so Dmitriy = Dmitry.
void _emit(Units out, int code, int start, int end) {
  if (code == _i && out.length > 0 && out.codes.last == _i) {
    out.ends.last = end;
    return;
  }
  out.add(code, start, end);
}

(String, String)? _ruleAt(List<int> codes, int i) {
  final c = codes[i];
  if (c >= 0x80 || !_ruleFirst[c]) return null;
  for (final rule in _rules) {
    if (_hasAt(codes, i, rule.$1)) return rule;
  }
  return null;
}

bool _hasAt(List<int> codes, int i, String s) {
  if (i < 0 || i + s.length > codes.length) return false;
  for (var j = 0; j < s.length; j++) {
    if (codes[i + j] != s.codeUnitAt(j)) return false;
  }
  return true;
}
