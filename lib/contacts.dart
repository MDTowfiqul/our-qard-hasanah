// Tap-to-contact link normalization (2026-12-12 auth round).
//
// Person/profile contact fields accept whatever the admin pastes —
// a full URL, a bare username, or a phone number — and these pure
// functions turn them into launchable links. Each returns null when
// the input carries nothing usable, so the UI simply hides that
// contact chip.

/// Digits (and a leading +) from a phone-ish string.
String _digits(String input) => input.replaceAll(RegExp(r'[^0-9+]'), '');

/// `tel:` link for a phone number, e.g. '01712-345678' ->
/// 'tel:01712345678'. Null when fewer than 6 digits.
String? telUrl(String phone) {
  final d = _digits(phone.trim());
  if (d.replaceAll('+', '').length < 6) return null;
  return 'tel:$d';
}

/// WhatsApp link. Accepts a wa.me / api.whatsapp.com URL, an
/// international number, or a Bangladeshi local number
/// (01XXXXXXXXX -> 8801XXXXXXXXX, the app's home context).
String? whatsAppUrl(String input) {
  final v = input.trim();
  if (v.isEmpty) return null;
  final lower = v.toLowerCase();
  if (lower.contains('wa.me/') || lower.contains('api.whatsapp.com')) {
    final match = RegExp(r'(?:wa\.me/|phone=)(\+?\d+)').firstMatch(lower);
    if (match == null) return null;
    return 'https://wa.me/${match.group(1)!.replaceAll('+', '')}';
  }
  var d = _digits(v).replaceAll('+', '');
  if (d.startsWith('00')) d = d.substring(2);
  // Bangladeshi local mobile: 01 + 9 digits -> add country code 880.
  if (RegExp(r'^01\d{9}$').hasMatch(d)) d = '880${d.substring(1)}';
  if (d.length < 8) return null;
  return 'https://wa.me/$d';
}

/// Messenger link. Accepts an m.me / facebook.com URL or a bare
/// username. Phone numbers are not valid Messenger IDs here.
String? messengerUrl(String input) {
  final v = input.trim();
  if (v.isEmpty) return null;
  final lower = v.toLowerCase();
  final urlMatch = RegExp(r'(?:m\.me/|facebook\.com/)([A-Za-z0-9.]+)')
      .firstMatch(lower);
  if (urlMatch != null) return 'https://m.me/${urlMatch.group(1)}';
  final user = v.replaceFirst('@', '');
  if (!RegExp(r'^[A-Za-z0-9.]{3,}$').hasMatch(user)) return null;
  return 'https://m.me/$user';
}

/// Telegram link. Accepts a t.me URL, an @username, or a bare
/// username (Telegram usernames are 5+ chars, letters/digits/_).
String? telegramUrl(String input) {
  final v = input.trim();
  if (v.isEmpty) return null;
  final lower = v.toLowerCase();
  final urlMatch = RegExp(r't\.me/([A-Za-z0-9_]+)').firstMatch(lower);
  if (urlMatch != null) return 'https://t.me/${urlMatch.group(1)}';
  final user = v.replaceFirst('@', '');
  if (!RegExp(r'^[A-Za-z][A-Za-z0-9_]{4,}$').hasMatch(user)) return null;
  return 'https://t.me/$user';
}
