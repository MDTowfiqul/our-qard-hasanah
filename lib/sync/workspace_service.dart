import 'package:cloud_firestore/cloud_firestore.dart';

import '../principles_content.dart';
import 'workspace.dart';

/// Workspace lifecycle boundary (2026-12-12 auth round): personal
/// spaces, group creation with an invite key, joining by key, and
/// member management. Data sync (persons/loans/activity) stays in
/// SyncService; this service owns only the workspace documents.
abstract class WorkspaceService {
  /// Every workspace [uid] belongs to (personal + groups).
  Future<List<Workspace>> listMine(String uid);

  /// A fresh, empty personal space; the user is its admin.
  Future<Workspace> createPersonal({required String uid, required String name});

  /// A fresh, empty group workspace; the creator is admin and gets
  /// a 6-character invite key to share.
  Future<Workspace> createGroup({
    required String uid,
    required String memberName,
    required String groupName,
  });

  /// Join a group by invite key. Null when no group carries that
  /// key (or it is already joined — then the workspace is returned).
  Future<Workspace?> joinByKey({
    required String uid,
    required String memberName,
    required String inviteKey,
  });

  /// Admin removes a member. The admin cannot remove themselves.
  Future<void> removeMember({
    required String workspaceId,
    required String memberUid,
  });

  /// A member leaves a group (admins keep their workspace; leaving
  /// as admin is not offered in the UI).
  Future<void> leave({required String workspaceId, required String uid});

  /// Mirror a profile name change into the member entry.
  Future<void> updateMemberName({
    required String workspaceId,
    required String uid,
    required String name,
  });

  /// Admin renames the workspace.
  Future<void> renameWorkspace({
    required String workspaceId,
    required String name,
  });

  /// Admin replaces the invite key: the old key stops working, a
  /// fresh 6-character key is returned.
  Future<String> regenerateInviteKey({required Workspace workspace});

  /// Admin saves the workspace's principles override.
  Future<void> savePrinciples({
    required String workspaceId,
    required List<PrincipleSection> principles,
  });

  /// Admin saves the workspace's imported pre-app history titles
  /// (v1.0.2). Written on import/restore; members only read them
  /// through the workspace doc.
  Future<void> saveHistoryTitles({
    required String workspaceId,
    required List<String> historyTitles,
  });

  /// Admin deletes the workspace: invite key, subcollection
  /// documents (best-effort — Firestore has no cascade), then the
  /// workspace document itself.
  Future<void> deleteWorkspace({required Workspace workspace});
}

/// Firestore implementation. Join works without listing workspaces:
/// `inviteKeys/{key}` holds only the workspace ID and is readable
/// (get, not list) by any signed-in user; the join itself is a
/// self-add update the rules restrict to adding only oneself.
class FirestoreWorkspaceService implements WorkspaceService {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _workspaces =>
      _db.collection('workspaces');

  Workspace _newWorkspace({
    required String uid,
    required String memberName,
    required String name,
    required String kind,
    required String inviteKey,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return Workspace(
      id: 'w-$now-${DateTime.now().microsecond}',
      name: name,
      kind: kind,
      inviteKey: inviteKey,
      adminUid: uid,
      members: {
        uid: WorkspaceMember(
          uid: uid,
          name: memberName,
          role: 'admin',
          joinedAt: now,
        ),
      },
      createdAt: now,
    );
  }

  @override
  Future<List<Workspace>> listMine(String uid) async {
    final snap = await _workspaces
        .where('memberUids', arrayContains: uid)
        .get();
    final list = snap.docs
        .map((d) => Workspace.fromJson({...d.data(), 'id': d.id}))
        .toList();
    list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  @override
  Future<Workspace> createPersonal({
    required String uid,
    required String name,
  }) async {
    final ws = _newWorkspace(
      uid: uid,
      memberName: name,
      name: 'আমার হিসাব',
      kind: 'personal',
      inviteKey: '',
    );
    await _workspaces.doc(ws.id).set(ws.toJson());
    return ws;
  }

  @override
  Future<Workspace> createGroup({
    required String uid,
    required String memberName,
    required String groupName,
  }) async {
    // Retry on the (rare) invite-key collision: creating the
    // inviteKeys doc fails in the rules if another workspace owns
    // the key, because only its admin may write it.
    for (var attempt = 0; attempt < 5; attempt++) {
      final key = generateAccessKey();
      final ws = _newWorkspace(
        uid: uid,
        memberName: memberName,
        name: groupName.trim().isEmpty ? 'কর্যে হাসানা' : groupName.trim(),
        kind: 'group',
        inviteKey: key,
      );
      await _workspaces.doc(ws.id).set(ws.toJson());
      try {
        await _db.doc('inviteKeys/$key').set({
          'workspaceId': ws.id,
          'adminUid': uid,
          'createdAt': ws.createdAt,
        });
        return ws;
      } on FirebaseException {
        // Key taken by another group: remove the orphan workspace
        // doc best-effort (admin delete is allowed) and retry.
        try {
          await _workspaces.doc(ws.id).delete();
        } catch (_) {}
        if (attempt == 4) rethrow;
      }
    }
    throw StateError('unreachable');
  }

  @override
  Future<Workspace?> joinByKey({
    required String uid,
    required String memberName,
    required String inviteKey,
  }) async {
    final key = inviteKey.trim().toUpperCase();
    if (!isValidAccessKey(key)) return null;
    final keyDoc = await _db.doc('inviteKeys/$key').get();
    if (!keyDoc.exists) return null;
    final workspaceId = keyDoc.data()?['workspaceId'] as String?;
    if (workspaceId == null || workspaceId.isEmpty) return null;
    final ref = _workspaces.doc(workspaceId);
    // Read may be denied before joining (rules: members only) —
    // that is expected; the self-add update below is the join.
    Workspace? existing;
    try {
      final snap = await ref.get();
      if (snap.exists) {
        existing = Workspace.fromJson({...snap.data()!, 'id': snap.id});
      }
    } on FirebaseException {
      existing = null;
    }
    if (existing != null && existing.isMember(uid)) return existing;
    final now = DateTime.now().millisecondsSinceEpoch;
    await ref.update({
      'members.$uid': {'name': memberName, 'role': 'member', 'joinedAt': now},
      'memberUids': FieldValue.arrayUnion([uid]),
    });
    final snap = await ref.get();
    return Workspace.fromJson({...snap.data()!, 'id': snap.id});
  }

  @override
  Future<void> removeMember({
    required String workspaceId,
    required String memberUid,
  }) async {
    await _workspaces.doc(workspaceId).update({
      'members.$memberUid': FieldValue.delete(),
      'memberUids': FieldValue.arrayRemove([memberUid]),
    });
  }

  @override
  Future<void> leave({required String workspaceId, required String uid}) =>
      removeMember(workspaceId: workspaceId, memberUid: uid);

  @override
  Future<void> updateMemberName({
    required String workspaceId,
    required String uid,
    required String name,
  }) async {
    await _workspaces.doc(workspaceId).update({'members.$uid.name': name});
  }

  @override
  Future<void> renameWorkspace({
    required String workspaceId,
    required String name,
  }) async {
    await _workspaces.doc(workspaceId).update({'name': name.trim()});
  }

  @override
  Future<String> regenerateInviteKey({required Workspace workspace}) async {
    for (var attempt = 0; attempt < 5; attempt++) {
      final key = generateAccessKey();
      if (key == workspace.inviteKey) continue;
      try {
        await _db.doc('inviteKeys/$key').set({
          'workspaceId': workspace.id,
          'adminUid': workspace.adminUid,
          'createdAt': DateTime.now().millisecondsSinceEpoch,
        });
      } on FirebaseException {
        if (attempt == 4) rethrow;
        continue;
      }
      await _workspaces.doc(workspace.id).update({'inviteKey': key});
      if (workspace.inviteKey.isNotEmpty) {
        try {
          await _db.doc('inviteKeys/${workspace.inviteKey}').delete();
        } catch (_) {}
      }
      return key;
    }
    throw StateError('unreachable');
  }

  @override
  Future<void> savePrinciples({
    required String workspaceId,
    required List<PrincipleSection> principles,
  }) async {
    await _workspaces.doc(workspaceId).update({
      'principles': principles.map((s) => s.toJson()).toList(),
    });
  }

  @override
  Future<void> saveHistoryTitles({
    required String workspaceId,
    required List<String> historyTitles,
  }) async {
    await _workspaces.doc(workspaceId).update({
      'historyTitles': historyTitles,
    });
  }

  @override
  Future<void> deleteWorkspace({required Workspace workspace}) async {
    final ref = _workspaces.doc(workspace.id);
    // Best-effort subcollection cleanup (Firestore has no cascade
    // delete on the client). Private details live one level deeper
    // under each person.
    Future<void> clearCollection(
      CollectionReference<Map<String, dynamic>> col,
    ) async {
      try {
        final snap = await col.limit(200).get();
        for (final doc in snap.docs) {
          await doc.reference.delete();
        }
      } catch (_) {}
    }

    try {
      final persons = await ref.collection('persons').limit(200).get();
      for (final p in persons.docs) {
        await clearCollection(p.reference.collection('private'));
      }
    } catch (_) {}
    for (final name in ['persons', 'loans', 'activity', 'backups', 'members']) {
      await clearCollection(ref.collection(name));
    }
    if (workspace.inviteKey.isNotEmpty) {
      try {
        await _db.doc('inviteKeys/${workspace.inviteKey}').delete();
      } catch (_) {}
    }
    await ref.delete();
  }
}
