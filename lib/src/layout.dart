import 'normalize.dart';

const _en = "`qwertyuiop[]asdfghjkl;'zxcvbnm,.";
const _ru = 'ёйцукенгшщзхъфывапролджэячсмитьбю';

final _swap = {
  for (var i = 0; i < _en.length; i++) ...{
    _en.codeUnitAt(i): _ru.codeUnitAt(i),
    _ru.codeUnitAt(i): _en.codeUnitAt(i),
  },
};

/// Retypes [text] in the other layout of a QWERTY/ЙЦУКЕН keyboard, keeping
/// letter case: `ghbdtn` → `привет`, `руддщ` → `hello`.
String swapKeyboardLayout(String text) {
  final out = StringBuffer();
  for (final c in text.codeUnits) {
    final lower = lowerCase(c);
    final swapped = _swap[lower];
    if (swapped == null) {
      out.writeCharCode(c);
    } else if (lower == c) {
      out.writeCharCode(swapped);
    } else {
      out.write(String.fromCharCode(swapped).toUpperCase());
    }
  }
  return out.toString();
}
