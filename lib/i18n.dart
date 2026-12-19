import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// UI language (Round 3): English is the main language, Bengali is
/// secondary. Every user-facing string goes through [t]; stored data
/// (names, ordinals, statuses) is never translated.
///
/// The choice is persisted per device in SharedPreferences and
/// applied by rebuilding the app (see QardHasanahApp).
const String langKey = 'qard-hasanah-lang';

/// 'en' (default) or 'bn'.
final ValueNotifier<String> langNotifier = ValueNotifier<String>('en');

bool get isBn => langNotifier.value == 'bn';

/// Pick the string for the current language.
String t(String en, String bn) => isBn ? bn : en;

/// Bengali digits (০১২৩৪৫৬৭৮৯) for numbers inside Bengali text,
/// matching the Notion timeline's style (২৫০০ টাকা).
String bnDigits(Object n) => n
    .toString()
    .replaceAllMapped(RegExp(r'[0-9]'), (m) => '০১২৩৪৫৬৭৮৯'[int.parse(m[0]!)]);

/// '1 person' / '2 people' style counts in both languages.
String peopleCount(int n) =>
    isBn ? '${bnDigits(n)} জন' : (n == 1 ? '1 person' : '$n people');

/// Load the persisted language (default English). Never throws.
Future<void> loadLanguage() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    langNotifier.value = prefs.getString(langKey) == 'bn' ? 'bn' : 'en';
  } catch (_) {
    langNotifier.value = 'en';
  }
}

Future<void> setLanguage(String lang) async {
  langNotifier.value = lang == 'bn' ? 'bn' : 'en';
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(langKey, langNotifier.value);
  } catch (_) {}
}

/// Short date for backup labels etc.: 2026-12-12 17:30.
String stampLabel(DateTime at) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${at.year}-${two(at.month)}-${two(at.day)} ${two(at.hour)}:${two(at.minute)}';
}

/// Display label for a stored borrower status ('Done' |
/// 'In progress' | 'Not started'). Storage stays English.
String statusLabel(String status) => switch (status) {
  'Done' => t('Done', 'সম্পন্ন'),
  'In progress' => t('In progress', 'চলমান'),
  'Not started' => t('Not started', 'শুরু হয়নি'),
  _ => status,
};
