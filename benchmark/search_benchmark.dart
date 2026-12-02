import 'dart:math';

import 'package:translit_search/translit_search.dart';

final _first = 'Александр Алексей Андрей Анна Дмитрий Евгений Екатерина Елена '
        'Иван Ксения Мария Михаил Наталья Ольга Павел Сергей Татьяна Юлия'
    .split(' ');
final _firstLatin = 'alexander aleksey andrei anna dmitriy evgeny ekaterina '
        'elena ivan xenia maria mikhail natalya olga pavel sergey tatiana julia'
    .split(' ');
final _last = 'Иванов Петров Смирнов Кузнецов Попов Соколов Михайлов Новиков '
        'Фёдоров Морозов Волков Лебедев Егоров Козлов Цветков Щукин Жуков '
        'Хабибуллин'
    .split(' ');
final _lastLatin = 'ivanov petrov smirnov kuznetsov popov sokolov mikhailov '
        'novikov fedorov morozov volkov lebedev egorov kozlov tsvetkov shchukin '
        'zhukov khabibullin'
    .split(' ');

typedef Contact = ({String name, String login});
typedef Keys = ({SearchKey name, SearchKey login});

var _sink = 0;

void main() {
  final contacts = _generate(10000);
  final keys = _index(contacts);
  final lowered = [
    for (final c in contacts) (name: c.name.toLowerCase(), login: c.login),
  ];

  print('${contacts.length} contacts, name + login\n');
  _report('build SearchKeys', () => _sink += _index(contacts).length);

  for (final input in ['mikhail', 'цветков', 'vb[fbk']) {
    final typed = [
      for (var i = 1; i <= input.length; i++) input.substring(0, i)
    ];
    _report('type "$input", per keystroke', () {
      for (final q in typed) {
        _sink += _search(q, keys).length;
      }
    }, divideBy: typed.length);
    print('  hits for "$input": ${_search(input, keys).length}');
  }

  _report('baseline toLowerCase().contains, per keystroke', () {
    for (final q in ['m', 'mi', 'mik', 'mikh', 'mikha', 'mikhai', 'mikhail']) {
      _sink += lowered
          .where((c) => c.name.contains(q) || c.login.contains(q))
          .length;
    }
  }, divideBy: 7);

  if (_sink == 0) print('');
}

List<Contact> _generate(int count) {
  final random = Random(42);
  final contacts = <Contact>[];
  for (var i = 0; i < count; i++) {
    final f = random.nextInt(_first.length);
    final l = random.nextInt(_last.length);
    contacts.add((
      name: '${_first[f]} ${_last[l]}',
      login: '${_firstLatin[f]}_${_lastLatin[l]}${random.nextInt(100)}',
    ));
  }
  return contacts;
}

List<Keys> _index(List<Contact> contacts) => [
      for (final c in contacts)
        (name: SearchKey(c.name), login: SearchKey(c.login)),
    ];

List<(int, TranslitMatch)> _search(String input, List<Keys> keys) {
  final query = SearchQuery(input);
  final hits = <(int, TranslitMatch)>[];
  for (var i = 0; i < keys.length; i++) {
    final a = query.match(keys[i].name);
    final b = query.match(keys[i].login);
    final best =
        a == null || (b != null && b.kind.compareTo(a.kind) > 0) ? b : a;
    if (best != null) hits.add((i, best));
  }
  return hits..sort((a, b) => b.$2.kind.compareTo(a.$2.kind));
}

void _report(String label, void Function() run, {int divideBy = 1}) {
  for (var i = 0; i < 5; i++) {
    run();
  }
  final times = <int>[];
  for (var i = 0; i < 21; i++) {
    final sw = Stopwatch()..start();
    run();
    times.add(sw.elapsedMicroseconds);
  }
  times.sort();
  final ms = times[times.length ~/ 2] / divideBy / 1000;
  print('${label.padRight(48)} ${ms.toStringAsFixed(2)} ms');
}
