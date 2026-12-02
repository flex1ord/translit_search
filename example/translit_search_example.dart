import 'package:translit_search/translit_search.dart';

void main() {
  const contacts = [
    'Михаил Петров',
    'Иван Михайлов',
    'Юлия Цветкова',
    'Ксения',
    'sasha_k',
  ];
  final keys = [for (final c in contacts) SearchKey(c)];

  for (final input in ['mikh', 'tsvet', 'xen', 'cfif']) {
    final query = SearchQuery(input);
    final hits = [
      for (final key in keys)
        if (query.match(key) case final m?) (key.text, m),
    ]..sort((a, b) => b.$2.kind.compareTo(a.$2.kind));
    print('$input: ${hits.map((h) => highlight(h.$1, h.$2)).join(', ')}');
  }
}

String highlight(String text, TranslitMatch m) =>
    '${text.substring(0, m.start)}[${text.substring(m.start, m.end)}]'
    '${text.substring(m.end)}';
