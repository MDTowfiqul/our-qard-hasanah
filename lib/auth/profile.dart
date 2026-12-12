/// The signed-in user's own profile, stored at `users/{uid}` in
/// Firestore (owner read/write only in the rules). The avatar is
/// initials-only — no image upload in this round.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    this.phone = '',
    this.whatsapp = '',
    this.messenger = '',
    this.telegram = '',
  });

  final String uid;
  final String name;
  final String email;
  final String phone;
  final String whatsapp;
  final String messenger;
  final String telegram;

  String get initial {
    final n = name.trim();
    if (n.isNotEmpty) return n[0];
    final e = email.trim();
    return e.isEmpty ? '?' : e[0].toUpperCase();
  }

  factory UserProfile.fromJson(String uid, Map<String, dynamic> j) =>
      UserProfile(
        uid: uid,
        name: j['name'] as String? ?? '',
        email: j['email'] as String? ?? '',
        phone: j['phone'] as String? ?? '',
        whatsapp: j['whatsapp'] as String? ?? '',
        messenger: j['messenger'] as String? ?? '',
        telegram: j['telegram'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    'phone': phone,
    'whatsapp': whatsapp,
    'messenger': messenger,
    'telegram': telegram,
  };

  UserProfile copyWith({
    String? name,
    String? phone,
    String? whatsapp,
    String? messenger,
    String? telegram,
  }) => UserProfile(
    uid: uid,
    name: name ?? this.name,
    email: email,
    phone: phone ?? this.phone,
    whatsapp: whatsapp ?? this.whatsapp,
    messenger: messenger ?? this.messenger,
    telegram: telegram ?? this.telegram,
  );
}
