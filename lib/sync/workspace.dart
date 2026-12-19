import 'dart:math';

import '../principles_content.dart';

/// One workspace member, keyed by Firebase UID in [Workspace.members].
class WorkspaceMember {
  const WorkspaceMember({
    required this.uid,
    required this.name,
    required this.role,
    required this.joinedAt,
  });

  final String uid;
  final String name;
  // 'admin' (the creator) or 'member'.
  final String role;
  final int joinedAt;

  bool get isAdmin => role == 'admin';

  factory WorkspaceMember.fromJson(String uid, Map<String, dynamic> j) =>
      WorkspaceMember(
        uid: uid,
        name: j['name'] as String? ?? '',
        role: j['role'] as String? ?? 'member',
        joinedAt: j['joinedAt'] as int? ?? 0,
      );

  Map<String, dynamic> toJson() => {
    'name': name,
    'role': role,
    'joinedAt': joinedAt,
  };

  WorkspaceMember copyWith({String? name, String? role}) => WorkspaceMember(
    uid: uid,
    name: name ?? this.name,
    role: role ?? this.role,
    joinedAt: joinedAt,
  );
}

/// A workspace (2026-12-12 auth round, v2): either one person's
/// private space (`kind: 'personal'`, admin = the person) or a
/// group's shared space (`kind: 'group'`, creator = admin, others
/// join with the 6-character [inviteKey]).
///
/// Firestore shape at `workspaces/{id}`:
/// `{name, kind, inviteKey, adminUid, members: {uid: {name, role,
/// joinedAt}}, memberUids: [uid...], createdAt}`. `memberUids`
/// mirrors the members map keys so "my workspaces" is one
/// array-contains query that the security rules can prove.
class Workspace {
  Workspace({
    required this.id,
    required this.name,
    required this.kind,
    required this.inviteKey,
    required this.adminUid,
    required this.members,
    required this.createdAt,
    this.principles,
    this.historyTitles = const [],
  });

  final String id;
  final String name;
  // 'personal' | 'group'
  final String kind;
  // 6-char join key for groups; '' for personal spaces.
  final String inviteKey;
  final String adminUid;
  final Map<String, WorkspaceMember> members;
  final int createdAt;

  /// Admin-edited principles override (Round 3). Null = the bundled
  /// default text is shown. Stored on the workspace doc as a list
  /// of {titleEn, titleBn, bodyEn, bodyBn}; absent in older docs.
  final List<PrincipleSection>? principles;

  /// Pre-app transaction titles imported with a backup (v1.0.2):
  /// the recorded Notion-era timeline, shown under 'Earlier
  /// transactions' on the History screen. Empty for a brand-new
  /// workspace — History then shows nothing. Stored on the
  /// workspace doc; only the admin writes it (via import/restore).
  final List<String> historyTitles;

  List<PrincipleSection> get effectivePrinciples =>
      (principles == null || principles!.isEmpty)
      ? defaultPrinciples
      : principles!;

  bool get isPersonal => kind == 'personal';
  bool isAdmin(String uid) => uid == adminUid;
  bool isMember(String uid) => members.containsKey(uid);

  /// Only the admin (creator) can delete a person or a loan, see
  /// private borrower details, and remove members.
  bool canDelete(String uid) => isAdmin(uid);

  List<String> get memberUids => members.keys.toList();

  factory Workspace.fromJson(Map<String, dynamic> j) {
    final rawMembers = j['members'];
    final members = <String, WorkspaceMember>{};
    if (rawMembers is Map) {
      rawMembers.forEach((uid, value) {
        if (value is Map) {
          members[uid.toString()] = WorkspaceMember.fromJson(
            uid.toString(),
            value.cast<String, dynamic>(),
          );
        }
      });
    }
    return Workspace(
      id: j['id'] as String? ?? '',
      name: j['name'] as String? ?? 'Qard Hasanah',
      kind: j['kind'] as String? ?? 'group',
      inviteKey: j['inviteKey'] as String? ?? '',
      adminUid: j['adminUid'] as String? ?? '',
      members: members,
      createdAt: j['createdAt'] as int? ?? 0,
      principles: _principlesFromJson(j['principles']),
      historyTitles: _historyTitlesFromJson(j['historyTitles']),
    );
  }

  static List<String> _historyTitlesFromJson(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<String>()
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  static List<PrincipleSection>? _principlesFromJson(Object? raw) {
    if (raw is! List) return null;
    final sections = raw
        .whereType<Map>()
        .map((e) => PrincipleSection.fromJson(e.cast<String, dynamic>()))
        .where((s) => s.titleEn.isNotEmpty || s.titleBn.isNotEmpty)
        .toList();
    return sections.isEmpty ? null : sections;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'kind': kind,
    'inviteKey': inviteKey,
    'adminUid': adminUid,
    'members': {for (final e in members.entries) e.key: e.value.toJson()},
    'memberUids': memberUids,
    'createdAt': createdAt,
    if (principles != null)
      'principles': principles!.map((s) => s.toJson()).toList(),
    if (historyTitles.isNotEmpty) 'historyTitles': historyTitles,
  };

  Workspace copyWith({
    String? name,
    String? inviteKey,
    Map<String, WorkspaceMember>? members,
    List<PrincipleSection>? principles,
    List<String>? historyTitles,
  }) => Workspace(
    id: id,
    name: name ?? this.name,
    kind: kind,
    inviteKey: inviteKey ?? this.inviteKey,
    adminUid: adminUid,
    members: members ?? this.members,
    createdAt: createdAt,
    principles: principles ?? this.principles,
    historyTitles: historyTitles ?? this.historyTitles,
  );
}

/// Allowed key characters: A–Z and 0–9, excluding 0/O/1/I so a key read
/// off a phone screen cannot be misread.
const String _keyChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/// A 6-character invite key, e.g. 'K7M2QX'.
String generateAccessKey([Random? random]) {
  final r = random ?? Random.secure();
  return String.fromCharCodes(
    List.generate(6, (_) => _keyChars.codeUnitAt(r.nextInt(_keyChars.length))),
  );
}

/// True when [key] is exactly 6 allowed characters.
bool isValidAccessKey(String key) =>
    key.length == 6 && key.split('').every(_keyChars.contains);
