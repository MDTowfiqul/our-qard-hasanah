import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../auth/profile.dart';
import '../i18n.dart';
import '../models.dart';
import '../store.dart';
import 'activity.dart';

/// Notification payload for an [ActivityEvent], ListKori-style:
/// title names the actor, body is the Bengali event line in Taka.
Map<String, String> pushPayloadFor(ActivityEvent event) => {
  'title': '${event.actorName} — ${t('Qard Hasanah', 'কর্যে হাসানা')}',
  'body': event.describe(),
};

/// Last write wins on the same document ID: the loan with the larger
/// `created` timestamp wins; on a tie the remote (later-arriving)
/// write wins. The losing edit is NOT silently dropped — callers
/// append it to the activity feed as an edit event (Task 20).
Loan resolveConflict(Loan local, Loan remote) =>
    remote.created >= local.created ? remote : local;

/// Firestore sync layer. The local per-workspace store is the
/// offline cache; this service mirrors persons, loans and activity
/// events to Firestore under:
///   `workspaces/{workspaceId}/persons/{personId}` (public fields)
///   `workspaces/{workspaceId}/persons/{personId}/private/details`
///       (admin-only private fields — see models.dart)
///   `workspaces/{workspaceId}/loans/{loanId}`
///   `workspaces/{workspaceId}/activity/{eventId}`
///   `users/{uid}` (own profile)
///
/// Firebase is initialised with explicit [firebaseOptions], so no
/// google-services Gradle plugin is needed — the CI scaffold builds
/// from a fresh `flutter create` and still works.
///
/// Safe when Firebase is unavailable (tests, init failure): [init]
/// never throws, [available] is false, streams are empty, pushes
/// are no-ops.
class SyncService {
  SyncService._();

  /// Explicit Firebase config for project `qard-hasanah-a43c7`
  /// (verified in Firebase Console 2026-12-09; Spark plan).
  /// These are Firebase *client* keys: they ship inside every
  /// Firebase app and are not secrets — Firestore rules are the
  /// access control. The same values live in
  /// `android/app/google-services.json`.
  static const FirebaseOptions firebaseOptions = FirebaseOptions(
    apiKey: 'AIzaSyAU06cwUNBHzlz33iTH-6IGahYAIJM5PW4',
    appId: '1:459340972317:android:01ddf6d85e26ff656261f4',
    messagingSenderId: '459340972317',
    projectId: 'qard-hasanah-a43c7',
    authDomain: 'qard-hasanah-a43c7.firebaseapp.com',
    storageBucket: 'qard-hasanah-a43c7.firebasestorage.app',
  );

  /// True when the Firebase config is compiled into the app.
  static bool get configPresent => true;

  static bool _initialized = false;
  static bool _available = false;

  /// True once Firebase initialised successfully.
  static bool get available => _available;

  /// The workspace queued writes belong to, and whether the signed-in
  /// user is its admin (only admins may write private details).
  static String? _currentWorkspaceId;
  static bool _currentIsAdmin = false;
  static String? get currentWorkspaceId => _currentWorkspaceId;
  static bool get currentIsAdmin => _currentIsAdmin;
  static void setWorkspace(String? workspaceId, {bool isAdmin = false}) {
    _currentWorkspaceId = workspaceId;
    _currentIsAdmin = isAdmin;
  }

  /// Pending writes (by loan/person ID) in SharedPreferences under
  /// `qard-hasanah-queue-v1`. Entries are maps
  /// `{type: 'loan'|'person', id: ..., workspaceId: ...}`.
  static const String queueKey = 'qard-hasanah-queue-v1';

  static List<Map<String, dynamic>> _readQueue(SharedPreferences prefs) {
    final raw = prefs.getString(queueKey);
    if (raw == null) return [];
    try {
      final data = jsonDecode(raw);
      if (data is! List) return [];
      return data.whereType<Map<String, dynamic>>().toList();
    } catch (_) {
      return [];
    }
  }

  /// Queue a loan for sync: upsert it into the workspace cache
  /// first (same idempotency as [QardStore.upsertLoan]), then
  /// record its ID for [flushQueue]. Pushes immediately when
  /// online; the entry stays queued if the push fails.
  static Future<void> queueLoan(Loan loan) async {
    final ws = _currentWorkspaceId;
    final store = await QardStore.load(workspaceId: ws);
    store.upsertLoan(loan);
    await store.save();
    if (ws == null) return;
    final prefs = await SharedPreferences.getInstance();
    final queued = _readQueue(prefs);
    final exists = queued.any(
      (e) =>
          e['type'] == 'loan' && e['id'] == loan.id && e['workspaceId'] == ws,
    );
    if (!exists) {
      queued.add({'type': 'loan', 'id': loan.id, 'workspaceId': ws});
      await prefs.setString(queueKey, jsonEncode(queued));
    }
    if (_available) await flushQueue();
  }

  /// Queue a person for sync. Same contract as [queueLoan].
  static Future<void> queuePerson(Person person) async {
    final ws = _currentWorkspaceId;
    final store = await QardStore.load(workspaceId: ws);
    store.upsertPerson(person);
    await store.save();
    if (ws == null) return;
    final prefs = await SharedPreferences.getInstance();
    final queued = _readQueue(prefs);
    final exists = queued.any(
      (e) =>
          e['type'] == 'person' &&
          e['id'] == person.id &&
          e['workspaceId'] == ws,
    );
    if (!exists) {
      queued.add({'type': 'person', 'id': person.id, 'workspaceId': ws});
      await prefs.setString(queueKey, jsonEncode(queued));
    }
    if (_available) await flushQueue();
  }

  /// Push every queued write to Firestore, in queue order, then
  /// clear the queue. While offline the queue is left untouched.
  /// Entries that fail to push stay queued. Person entries push
  /// private details only when the current user is that workspace's
  /// admin (the rules deny it otherwise).
  static Future<void> flushQueue() async {
    final prefs = await SharedPreferences.getInstance();
    final queued = _readQueue(prefs);
    if (queued.isEmpty) return;
    if (!_available) return;
    final remaining = <Map<String, dynamic>>[];
    final stores = <String, QardStore>{};
    for (final entry in queued) {
      final type = entry['type'] as String? ?? '';
      final id = entry['id'] as String? ?? '';
      final ws = entry['workspaceId'] as String? ?? '';
      var ok = true;
      try {
        final store = stores[ws] ??= await QardStore.load(workspaceId: ws);
        if (type == 'loan') {
          final found = store.loans.where((l) => l.id == id).toList();
          if (found.isNotEmpty) await pushLoan(ws, found.first);
        } else if (type == 'person') {
          final found = store.persons.where((p) => p.id == id).toList();
          if (found.isNotEmpty) {
            await pushPerson(
              ws,
              found.first,
              includePrivate: ws == _currentWorkspaceId && _currentIsAdmin,
            );
          }
        }
      } catch (_) {
        ok = false;
      }
      if (!ok) remaining.add(entry);
    }
    if (remaining.isEmpty) {
      await prefs.remove(queueKey);
    } else {
      await prefs.setString(queueKey, jsonEncode(remaining));
    }
  }

  /// Initialise Firebase. Never throws: on failure the service
  /// stays unavailable and the app reports no connection.
  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await Firebase.initializeApp(options: firebaseOptions);
      _available = true;
    } catch (_) {
      _available = false;
    }
  }

  static CollectionReference<Map<String, dynamic>> _persons(
    String workspaceId,
  ) => FirebaseFirestore.instance.collection('workspaces/$workspaceId/persons');

  static CollectionReference<Map<String, dynamic>> _loans(String workspaceId) =>
      FirebaseFirestore.instance.collection('workspaces/$workspaceId/loans');

  static CollectionReference<Map<String, dynamic>> _activity(
    String workspaceId,
  ) =>
      FirebaseFirestore.instance.collection('workspaces/$workspaceId/activity');

  /// Live public person records for a workspace. Private details
  /// are fetched separately by admins ([fetchPrivateDetails]) and
  /// merged locally — they never stream to member devices.
  static Stream<List<Person>> personsStream(String workspaceId) {
    if (!_available) return Stream.value(const <Person>[]);
    return _persons(workspaceId)
        .snapshots()
        .map((s) => s.docs.map((d) => Person.fromJson(d.data())).toList());
  }

  /// Live loans for a workspace. Empty stream while unavailable.
  static Stream<List<Loan>> loansStream(String workspaceId) {
    if (!_available) return Stream.value(const <Loan>[]);
    return _loans(workspaceId)
        .snapshots()
        .map((s) => s.docs.map((d) => Loan.fromJson(d.data())).toList());
  }

  /// Live activity events for a workspace, newest first.
  static Stream<List<ActivityEvent>> activityStream(String workspaceId) {
    if (!_available) return Stream.value(const <ActivityEvent>[]);
    return _activity(workspaceId)
        .orderBy('at', descending: true)
        .limit(200)
        .snapshots()
        .map(
          (s) => s.docs.map((d) => ActivityEvent.fromJson(d.data())).toList(),
        );
  }

  /// Write a person's public fields by document ID; with
  /// [includePrivate] (admin only) also the private details doc.
  static Future<void> pushPerson(
    String workspaceId,
    Person person, {
    bool includePrivate = false,
  }) async {
    if (!_available) return;
    await _persons(workspaceId).doc(person.id).set(person.toPublicJson());
    if (includePrivate) {
      await _persons(workspaceId)
          .doc(person.id)
          .collection('private')
          .doc('details')
          .set(person.toPrivateJson());
    }
  }

  /// Fetch private details for [personIds] (admin only — the rules
  /// deny everyone else). Missing docs are simply absent.
  static Future<Map<String, Map<String, dynamic>>> fetchPrivateDetails(
    String workspaceId,
    Iterable<String> personIds,
  ) async {
    if (!_available) return {};
    final out = <String, Map<String, dynamic>>{};
    for (final id in personIds) {
      try {
        final snap = await _persons(workspaceId)
            .doc(id)
            .collection('private')
            .doc('details')
            .get();
        if (snap.exists && snap.data() != null) out[id] = snap.data()!;
      } catch (_) {
        // Not admin / offline: private fields stay empty locally.
      }
    }
    return out;
  }

  /// Write a loan by document ID. No-op while unavailable.
  static Future<void> pushLoan(String workspaceId, Loan loan) async {
    if (!_available) return;
    await _loans(workspaceId).doc(loan.id).set(loan.toJson());
  }

  /// Write an activity event by document ID. No-op while unavailable.
  static Future<void> pushActivity(
    String workspaceId,
    ActivityEvent event,
  ) async {
    if (!_available) return;
    await _activity(workspaceId).doc(event.id).set(event.toJson());
  }

  /// Delete a loan remotely (admin only in the rules).
  static Future<void> deleteLoan(String workspaceId, String loanId) async {
    if (!_available) return;
    await _loans(workspaceId).doc(loanId).delete();
  }

  /// Delete a person remotely, private details first (admin only).
  static Future<void> deletePerson(String workspaceId, String personId) async {
    if (!_available) return;
    try {
      await _persons(workspaceId)
          .doc(personId)
          .collection('private')
          .doc('details')
          .delete();
    } catch (_) {}
    await _persons(workspaceId).doc(personId).delete();
  }

  /// Push the whole local store to a workspace (import into a fresh
  /// workspace). Writes by document ID, so re-running never
  /// duplicates. Stored per-person totals go as recorded — never
  /// recomputed. Private details only with [includePrivate].
  static Future<void> pushAll(
    String workspaceId,
    QardStore store, {
    bool includePrivate = false,
  }) async {
    if (!_available) return;
    for (final p in store.persons) {
      await pushPerson(workspaceId, p, includePrivate: includePrivate);
    }
    for (final l in store.loans) {
      await pushLoan(workspaceId, l);
    }
    for (final e in store.activity) {
      await pushActivity(workspaceId, e);
    }
  }

  /// Load the signed-in user's profile doc; null when absent.
  static Future<UserProfile?> loadProfile(String uid) async {
    if (!_available) return null;
    final snap = await FirebaseFirestore.instance.doc('users/$uid').get();
    if (!snap.exists || snap.data() == null) return null;
    return UserProfile.fromJson(uid, snap.data()!);
  }

  /// Save the signed-in user's profile doc (owner-only in rules).
  static Future<void> saveProfile(UserProfile profile) async {
    if (!_available) return;
    await FirebaseFirestore.instance
        .doc('users/${profile.uid}')
        .set(profile.toJson());
  }

  /// Called when a push notification arrives while the app is open.
  static void Function()? onPushReceived;

  static bool _pushListenerSet = false;

  /// Register this device for push: request permission, register
  /// with FCM, and store the target under
  /// `workspaces/{workspaceId}/members/{uid}` for a future
  /// server-side trigger. Best-effort; never breaks the app.
  /// NOTE: delivery still needs a server-side trigger (follow-up).
  static Future<void> registerForPush(
    String workspaceId,
    String uid,
    String memberName,
  ) async {
    if (!_available) return;
    try {
      await FirebaseMessaging.instance.requestPermission();
      final targetFuture = FirebaseMessaging.instance.onRegistered.first;
      await FirebaseMessaging.instance.register();
      final target = await targetFuture.timeout(const Duration(seconds: 10));
      await FirebaseFirestore.instance
          .doc('workspaces/$workspaceId/members/$uid')
          .set({
            'name': memberName,
            'fcmTarget': target,
            'updatedAt': DateTime.now().millisecondsSinceEpoch,
          });
      if (!_pushListenerSet) {
        _pushListenerSet = true;
        FirebaseMessaging.onMessage.listen((_) {
          onPushReceived?.call();
        });
      }
    } catch (_) {
      // Push is best-effort.
    }
  }
}
