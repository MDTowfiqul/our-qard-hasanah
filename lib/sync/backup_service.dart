import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sync_service.dart';

/// One online backup snapshot of a workspace (Round 3): the whole
/// v1 export JSON in a single `data` string field. At this app's
/// scale (tens of KB) that sits far below Firestore's 1MB document
/// limit; if a workspace ever grows past ~900KB of export JSON the
/// snapshot write will fail and the UI reports it.
class WorkspaceBackup {
  const WorkspaceBackup({
    required this.id,
    required this.createdAt,
    required this.createdByUid,
    required this.createdByName,
    required this.label,
    required this.data,
    this.onDevice = false,
  });

  final String id;
  final int createdAt;
  final String createdByUid;
  final String createdByName;
  final String label;

  /// The v1 export JSON (persons + loans + activity).
  final String data;

  /// True for snapshots kept only on this device (non-admin or
  /// offline fallback — online snapshots are admin-only in rules).
  final bool onDevice;

  DateTime get at => DateTime.fromMillisecondsSinceEpoch(createdAt);

  Map<String, dynamic> toJson() => {
    'createdAt': createdAt,
    'createdByUid': createdByUid,
    'createdByName': createdByName,
    'label': label,
    'data': data,
  };

  factory WorkspaceBackup.fromJson(
    String id,
    Map<String, dynamic> j, {
    bool onDevice = false,
  }) => WorkspaceBackup(
    id: id,
    createdAt: j['createdAt'] as int? ?? 0,
    createdByUid: j['createdByUid'] as String? ?? '',
    createdByName: j['createdByName'] as String? ?? '',
    label: j['label'] as String? ?? '',
    data: j['data'] as String? ?? '',
    onDevice: onDevice,
  );
}

/// Backup boundary. Online snapshots live at
/// `workspaces/{id}/backups/{backupId}` and are admin-only in the
/// rules (they contain private borrower details). When the caller
/// is not the admin, or Firebase is unavailable, snapshots fall
/// back to a per-workspace list in SharedPreferences on this
/// device, so a restore never destroys the previous state.
abstract class BackupService {
  Future<List<WorkspaceBackup>> listBackups(
    String workspaceId, {
    required bool isAdmin,
  });

  Future<WorkspaceBackup> createBackup(
    String workspaceId, {
    required bool isAdmin,
    required String uid,
    required String name,
    required String label,
    required String data,
  });

  Future<void> deleteBackup(
    String workspaceId,
    WorkspaceBackup backup, {
    required bool isAdmin,
  });
}

class FirestoreBackupService implements BackupService {
  static String _localKey(String workspaceId) =>
      'qard-hasanah-local-backups-$workspaceId';

  static const int _localCap = 10;

  CollectionReference<Map<String, dynamic>> _col(String workspaceId) =>
      FirebaseFirestore.instance
          .collection('workspaces')
          .doc(workspaceId)
          .collection('backups');

  Future<List<WorkspaceBackup>> _listLocal(String workspaceId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localKey(workspaceId));
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map<String, dynamic>>()
          .map(
            (j) => WorkspaceBackup.fromJson(
              j['id'] as String? ?? '',
              j,
              onDevice: true,
            ),
          )
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveLocal(
    String workspaceId,
    List<WorkspaceBackup> backups,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final capped = [...backups]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    await prefs.setString(
      _localKey(workspaceId),
      jsonEncode([
        for (final b in capped.take(_localCap)) {'id': b.id, ...b.toJson()},
      ]),
    );
  }

  @override
  Future<List<WorkspaceBackup>> listBackups(
    String workspaceId, {
    required bool isAdmin,
  }) async {
    final local = await _listLocal(workspaceId);
    if (!isAdmin || !SyncService.available) return local;
    try {
      final snap = await _col(workspaceId)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();
      final online = snap.docs
          .map((d) => WorkspaceBackup.fromJson(d.id, d.data()))
          .toList();
      return [...online, ...local]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (_) {
      return local;
    }
  }

  @override
  Future<WorkspaceBackup> createBackup(
    String workspaceId, {
    required bool isAdmin,
    required String uid,
    required String name,
    required String label,
    required String data,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final backup = WorkspaceBackup(
      id: 'b-$now',
      createdAt: now,
      createdByUid: uid,
      createdByName: name,
      label: label,
      data: data,
      onDevice: !isAdmin || !SyncService.available,
    );
    if (backup.onDevice) {
      final existing = await _listLocal(workspaceId);
      await _saveLocal(workspaceId, [backup, ...existing]);
      return backup;
    }
    await _col(workspaceId).doc(backup.id).set(backup.toJson());
    return backup;
  }

  @override
  Future<void> deleteBackup(
    String workspaceId,
    WorkspaceBackup backup, {
    required bool isAdmin,
  }) async {
    if (backup.onDevice) {
      final existing = await _listLocal(workspaceId);
      await _saveLocal(
        workspaceId,
        existing.where((b) => b.id != backup.id).toList(),
      );
      return;
    }
    await _col(workspaceId).doc(backup.id).delete();
  }
}
