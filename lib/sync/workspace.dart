import 'dart:math';

/// Workspace + access key (Task 18). Local stub only: keys are generated
/// and validated locally; the Firestore lookup lands in Task 19 (see
/// TODO in [joinWorkspace]). Sync does not work yet — the Settings
/// screen says so, and nothing here claims otherwise.
class Workspace {
  Workspace({
    required this.id,
    required this.name,
    required this.accessKey,
    required this.memberNames,
  });

  final String id;
  final String name;
  final String accessKey;
  final List<String> memberNames;

  factory Workspace.fromJson(Map<String, dynamic> j) => Workspace(
        id: j['id'] as String,
        name: j['name'] as String? ?? 'কর্যে হাসানা',
        accessKey: j['accessKey'] as String? ?? '',
        memberNames: ((j['memberNames'] as List?) ?? const <String>[])
            .map((e) => e.toString())
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'accessKey': accessKey,
        'memberNames': memberNames,
      };
}

/// Allowed key characters: A–Z and 0–9, excluding 0/O/1/I so a key read
/// off a phone screen cannot be misread.
const String _keyChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/// A 6-character access key, e.g. 'K7M2QX'.
String generateAccessKey([Random? random]) {
  final r = random ?? Random.secure();
  return String.fromCharCodes(List.generate(
      6, (_) => _keyChars.codeUnitAt(r.nextInt(_keyChars.length))));
}

/// True when [key] is exactly 6 allowed characters.
bool isValidAccessKey(String key) =>
    key.length == 6 && key.split('').every(_keyChars.contains);

/// Local stub: validates the format only. Until Task 19 lands there is
/// no workspace to look up, so every key returns null.
Future<Workspace?> joinWorkspace(String accessKey) async {
  if (!isValidAccessKey(accessKey)) return null;
  // TODO(Phase 2, Task 19): look the key up in Firestore `workspaces`
  // and return the matching workspace.
  return null;
}
