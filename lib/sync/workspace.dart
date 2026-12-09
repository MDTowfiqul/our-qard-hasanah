import 'dart:math';

import 'sync_service.dart';

/// Workspace + access key (Tasks 18–19). Keys are generated and
/// validated locally; [joinWorkspace] looks the key up in Firestore
/// when sync is available, and returns null while offline.
/// NOTE: this file imports sync_service.dart and sync_service.dart
/// imports this file (for the [Workspace] type) — a circular import,
/// which Dart allows; it keeps the Firestore lookup inside the sync
/// layer instead of splitting it across files.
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

/// Look the key up in Firestore when sync is available; while offline
/// (or before Task 19) there is no workspace to find, so return null.
Future<Workspace?> joinWorkspace(String accessKey) async {
  if (!isValidAccessKey(accessKey)) return null;
  return SyncService.findWorkspaceByKey(accessKey);
}
