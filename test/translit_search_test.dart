import 'package:test/test.dart';
import 'package:translit_search/translit_search.dart';

String? hit(String query, String text, {bool fixLayout = true}) {
  final m = translitMatch(query, text, fixLayout: fixLayout);
  return m == null ? null : text.substring(m.start, m.end);
}

void main() {
  group('spelling variants', () {
    const variants = {
      'Михаил': ['mikhail', 'mihail'],
      'Юлия': ['yulia', 'julia', 'iuliia', 'yuliya'],
      'Цветков': ['tsvetkov', 'cvetkov'],
      'Ксения': ['xenia', 'ksenia', 'kseniya'],
      'Дмитрий': ['dmitry', 'dmitriy', 'dmitrij', 'dmitrii'],
      'Наталья': ['natalia', 'natalya', 'natalja'],
      'Щукин': ['shchukin', 'schukin', 'shukin'],
      'Андрей': ['andrey', 'andrei', 'andrej'],
      'Владимир': ['vladimir', 'wladimir'],
      'Олексій': ['oleksiy', 'oleksii'],
    };
    variants.forEach((cyrillic, latins) {
      for (final latin in latins) {
        test('$cyrillic ↔ $latin', () {
          expect(hit(cyrillic, latin), latin);
          expect(hit(latin, cyrillic), cyrillic);
        });
      }
    });
  });

  group('every typed prefix keeps the match', () {
    const typing = {
      'Михаил': 'mikhail',
      'Цветков': 'tsvetkov',
      'Щукин': 'shchukin',
      'Хабиб': 'khabib',
      'Ксения': 'xenia',
      'Юлия': 'yulia',
      'Mikhail': 'михаил',
      'Tsvetkov': 'цветков',
      'Shchukin': 'щукин',
      'Xenia': 'ксения',
      'Julia': 'юлия',
    };
    typing.forEach((name, typed) {
      test('$typed → $name', () {
        for (var i = 1; i <= typed.length; i++) {
          final query = typed.substring(0, i);
          expect(translitMatch(query, name)?.kind, MatchKind.prefix,
              reason: query);
        }
      });
    });
  });

  group('keyboard layout', () {
    test(
        'latin keys, cyrillic name', () => expect(hit('cfif', 'Саша'), 'Саша'));
    test('cyrillic keys, latin name',
        () => expect(hit('ыфырф', 'sasha'), 'sasha'));
    test('can be turned off',
        () => expect(hit('cfif', 'Саша', fixLayout: false), isNull));
    test('swapKeyboardLayout', () {
      expect(swapKeyboardLayout('ghbdtn'), 'привет');
      expect(swapKeyboardLayout('Руддщ'), 'Hello');
    });
  });

  group('match kind', () {
    test('prefix', () {
      expect(translitMatch('pet', 'Петров Иван')?.kind, MatchKind.prefix);
    });
    test('word prefix', () {
      expect(translitMatch('petr', 'Иван Петров')?.kind, MatchKind.wordPrefix);
      expect(
          translitMatch('petrov', 'ivan_petrov')?.kind, MatchKind.wordPrefix);
    });
    test('substring', () {
      expect(translitMatch('trov', 'Петров')?.kind, MatchKind.substring);
    });
    test('order', () {
      final kinds = [
        MatchKind.prefix,
        MatchKind.substring,
        MatchKind.wordPrefix
      ]..sort();
      expect(
          kinds, [MatchKind.substring, MatchKind.wordPrefix, MatchKind.prefix]);
    });
  });

  group('range in the original text', () {
    test('cyrillic text', () => expect(hit('mikh', 'Михаил'), 'Мих'));
    test('latin text', () => expect(hit('мих', 'Mikhail'), 'Mikh'));
    test('second word', () => expect(hit('петр', 'Иван Петров'), 'Петр'));
    test('after an emoji', () => expect(hit('саша', '😀 Саша'), 'Саша'));
  });

  test('blank query matches nothing', () {
    expect(translitMatch('', 'Саша'), isNull);
    expect(translitMatch('   ', 'Саша'), isNull);
    expect(SearchQuery(' ').isEmpty, isTrue);
  });

  test('no match', () => expect(translitMatch('oleg', 'Михаил'), isNull));
}
