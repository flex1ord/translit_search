/// Search across Cyrillic and Latin spellings and keyboard layouts:
/// «Михаил» finds `mikhail`, `cfif` finds «Саша».
library;

export 'src/layout.dart' show swapKeyboardLayout;
export 'src/search.dart';
