import 'dart:async';

import 'package:qard_hasanah/auth/auth_service.dart';
import 'package:qard_hasanah/principles_content.dart';
import 'package:qard_hasanah/sync/backup_service.dart';
import 'package:qard_hasanah/sync/workspace.dart';
import 'package:qard_hasanah/sync/workspace_service.dart';

/// In-memory auth for widget tests: starts signed in or out,
/// sign-in methods flip the state and emit.
class FakeAuthService implements AuthService {
  FakeAuthService([this._user]);

  AuthUser? _user;
  final _controller = StreamController<AuthUser?>.broadcast();

  @override
  Stream<AuthUser?> get authState async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  AuthUser? get currentUser => _user;

  void _set(AuthUser? user) {
    _user = user;
    _controller.add(user);
  }

  @override
  Future<void> signInWithGoogle() async => _set(
    const AuthUser(
      uid: 'u1',
      email: 'towfiq@example.com',
      displayName: 'Towfiqul',
    ),
  );

  @override
  Future<void> signInWithEmail(String email, String password) async =>
      _set(AuthUser(uid: 'u1', email: email, displayName: 'Towfiqul'));

  @override
  Future<void> signUpWithEmail(
    String name,
    String email,
    String password,
  ) async => _set(AuthUser(uid: 'u1', email: email, displayName: name));

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async => _set(null);
}

/// In-memory workspace service mirroring the Firestore semantics
/// the UI relies on (invite-key join, member removal, leave).
class FakeWorkspaceService implements WorkspaceService {
  FakeWorkspaceService([List<Workspace>? initial]) : workspaces = [...?initial];

  final List<Workspace> workspaces;
  var _counter = 0;

  Workspace _make({
    required String uid,
    required String memberName,
    required String name,
    required String kind,
    required String inviteKey,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return Workspace(
      id: 'w-test-${_counter++}',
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
  Future<List<Workspace>> listMine(String uid) async =>
      workspaces.where((w) => w.isMember(uid)).toList();

  @override
  Future<Workspace> createPersonal({
    required String uid,
    required String name,
  }) async {
    final ws = _make(
      uid: uid,
      memberName: name,
      name: 'আমার হিসাব',
      kind: 'personal',
      inviteKey: '',
    );
    workspaces.add(ws);
    return ws;
  }

  @override
  Future<Workspace> createGroup({
    required String uid,
    required String memberName,
    required String groupName,
  }) async {
    final ws = _make(
      uid: uid,
      memberName: memberName,
      name: groupName.trim().isEmpty ? 'কর্যে হাসানা' : groupName.trim(),
      kind: 'group',
      inviteKey: generateAccessKey(),
    );
    workspaces.add(ws);
    return ws;
  }

  @override
  Future<Workspace?> joinByKey({
    required String uid,
    required String memberName,
    required String inviteKey,
  }) async {
    final key = inviteKey.trim().toUpperCase();
    for (var i = 0; i < workspaces.length; i++) {
      final ws = workspaces[i];
      if (ws.inviteKey == key && key.isNotEmpty) {
        if (ws.isMember(uid)) return ws;
        final updated = ws.copyWith(
          members: {
            ...ws.members,
            uid: WorkspaceMember(
              uid: uid,
              name: memberName,
              role: 'member',
              joinedAt: DateTime.now().millisecondsSinceEpoch,
            ),
          },
        );
        workspaces[i] = updated;
        return updated;
      }
    }
    return null;
  }

  @override
  Future<void> removeMember({
    required String workspaceId,
    required String memberUid,
  }) async {
    for (var i = 0; i < workspaces.length; i++) {
      if (workspaces[i].id == workspaceId) {
        workspaces[i] = workspaces[i].copyWith(
          members: {
            for (final e in workspaces[i].members.entries)
              if (e.key != memberUid) e.key: e.value,
          },
        );
      }
    }
  }

  @override
  Future<void> leave({required String workspaceId, required String uid}) =>
      removeMember(workspaceId: workspaceId, memberUid: uid);

  @override
  Future<void> renameWorkspace({
    required String workspaceId,
    required String name,
  }) async {
    for (var i = 0; i < workspaces.length; i++) {
      if (workspaces[i].id == workspaceId) {
        workspaces[i] = workspaces[i].copyWith(name: name);
      }
    }
  }

  @override
  Future<String> regenerateInviteKey({required Workspace workspace}) async {
    final key = generateAccessKey();
    for (var i = 0; i < workspaces.length; i++) {
      if (workspaces[i].id == workspace.id) {
        workspaces[i] = workspaces[i].copyWith(inviteKey: key);
      }
    }
    return key;
  }

  @override
  Future<void> savePrinciples({
    required String workspaceId,
    required List<PrincipleSection> principles,
  }) async {
    for (var i = 0; i < workspaces.length; i++) {
      if (workspaces[i].id == workspaceId) {
        workspaces[i] = workspaces[i].copyWith(principles: principles);
      }
    }
  }

  @override
  Future<void> saveHistoryTitles({
    required String workspaceId,
    required List<String> historyTitles,
  }) async {
    for (var i = 0; i < workspaces.length; i++) {
      if (workspaces[i].id == workspaceId) {
        workspaces[i] = workspaces[i].copyWith(historyTitles: historyTitles);
      }
    }
  }

  @override
  Future<void> deleteWorkspace({required Workspace workspace}) async {
    workspaces.removeWhere((w) => w.id == workspace.id);
  }

  @override
  Future<void> updateMemberName({
    required String workspaceId,
    required String uid,
    required String name,
  }) async {
    for (var i = 0; i < workspaces.length; i++) {
      final ws = workspaces[i];
      if (ws.id == workspaceId && ws.members.containsKey(uid)) {
        workspaces[i] = ws.copyWith(
          members: {
            for (final e in ws.members.entries)
              e.key: e.key == uid ? e.value.copyWith(name: name) : e.value,
          },
        );
      }
    }
  }
}

/// A group workspace where [uid] is admin, preloaded for tests.
Workspace testGroupWorkspace({String uid = 'u1', String id = 'w-group'}) {
  return Workspace(
    id: id,
    name: 'আমাদের কর্যে হাসানা',
    kind: 'group',
    inviteKey: 'K7M2QX',
    adminUid: uid,
    members: {
      uid: WorkspaceMember(
        uid: uid,
        name: 'Towfiqul',
        role: 'admin',
        joinedAt: 1,
      ),
      'u2': const WorkspaceMember(
        uid: 'u2',
        name: 'Tamim',
        role: 'member',
        joinedAt: 2,
      ),
    },
    createdAt: 1,
  );
}


/// In-memory backups: one list per workspace, newest first.
class FakeBackupService implements BackupService {
  final Map<String, List<WorkspaceBackup>> byWorkspace = {};
  var _counter = 0;

  @override
  Future<List<WorkspaceBackup>> listBackups(
    String workspaceId, {
    required bool isAdmin,
  }) async => List.of(byWorkspace[workspaceId] ?? const []);

  @override
  Future<WorkspaceBackup> createBackup(
    String workspaceId, {
    required bool isAdmin,
    required String uid,
    required String name,
    required String label,
    required String data,
  }) async {
    final backup = WorkspaceBackup(
      id: 'b-${_counter++}',
      createdAt: DateTime.now().millisecondsSinceEpoch + _counter,
      createdByUid: uid,
      createdByName: name,
      label: label,
      data: data,
      onDevice: false,
    );
    byWorkspace.putIfAbsent(workspaceId, () => []).insert(0, backup);
    return backup;
  }

  @override
  Future<void> deleteBackup(
    String workspaceId,
    WorkspaceBackup backup, {
    required bool isAdmin,
  }) async {
    byWorkspace[workspaceId]?.removeWhere((b) => b.id == backup.id);
  }
}
