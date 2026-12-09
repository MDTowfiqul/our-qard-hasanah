import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models.dart';
import '../store.dart';
import 'activity.dart';
import 'workspace.dart';

/// Notification payload for an [ActivityEvent], ListKori-style:
/// title names the actor, body is the event line in Taka.
/// e.g. title 'Tamim — কর্যে হাসানা', body 'Tamim added loan ৳2,500'.
Map<String, String> pushPayloadFor(ActivityEvent event) => {
      'title': '${event.actorName} — কর্যে হাসানা',
      'body': event.describe(),
    };

/// Last write wins on the same document ID: the loan with the larger
/// `created` timestamp wins; on a tie the remote (later-arriving)
/// write wins. The losing edit is NOT silently dropped — callers
/// append it to the activity feed as an edit event (Task 20).
Loan resolveConflict(Loan local, Loan remote) =>
    remote.created >= local.created ? remote : local;

/// Firestore sync layer (Task 19). The Phase 1 local store stays the
/// offline cache; this service mirrors persons, loans and activity
/// events to Firestore under:
///   `workspaces/{workspaceId}/persons/{personId}`
///   `workspaces/{workspaceId}/loans/{loanId}`
///   `workspaces/{workspaceId}/activity/{eventId}`
///
/// Firebase is initialised with explicit [firebaseOptions], so no
/// google-services Gradle plugin (and no `google-services.json` at
/// build time) is needed — the CI scaffold builds from a fresh
/// `flutter create` and still works. `google-services.json` is kept
/// in the repo as the canonical config.
///
/// The service is safe when Firebase is unavailable (tests, or a
/// build where init fails): [init] never throws, [available] is
/// false, streams are empty, and pushes are no-ops — the app keeps
/// working offline on its local store.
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

  /// The workspace queued writes belong to, set when the user joins
  /// or creates a workspace (Settings) and restored on app start.
  /// Null means local-only: queue calls still save locally, but
  /// nothing is recorded for sync.
  static String? _currentWorkspaceId;
  static String? get currentWorkspaceId => _currentWorkspaceId;
  static void setWorkspace(String? workspaceId) {
    _currentWorkspaceId = workspaceId;
  }

  /// Who is using this device (Task 22). Defaults to the workspace
  /// creator; changed from the Settings member picker. Drives
  /// [Workspace.canDelete] and push registration.
  static String _currentMemberName = 'Towfiqul';
  static String get currentMemberName => _currentMemberName;
  static void setMemberName(String memberName) {
    _currentMemberName = memberName;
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
      return data
          .whereType<Map<String, dynamic>>()
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Queue a loan for sync: upsert it locally first (same idempotency
  /// as [QardStore.upsertLoan] — queuing twice writes it once), then
  /// record its ID for [flushQueue]. Pushes immediately when online;
  /// the entry stays queued if the push fails.
  static Future<void> queueLoan(Loan loan) async {
    final store = await QardStore.load();
    store.upsertLoan(loan);
    await store.save();
    final ws = _currentWorkspaceId;
    if (ws == null) return;
    final prefs = await SharedPreferences.getInstance();
    final queued = _readQueue(prefs);
    final exists = queued.any((e) =>
        e['type'] == 'loan' && e['id'] == loan.id && e['workspaceId'] == ws);
    if (!exists) {
      queued.add({'type': 'loan', 'id': loan.id, 'workspaceId': ws});
      await prefs.setString(queueKey, jsonEncode(queued));
    }
    if (_available) await flushQueue();
  }

  /// Queue a person for sync. Same contract as [queueLoan].
  static Future<void> queuePerson(Person person) async {
    final store = await QardStore.load();
    store.upsertPerson(person);
    await store.save();
    final ws = _currentWorkspaceId;
    if (ws == null) return;
    final prefs = await SharedPreferences.getInstance();
    final queued = _readQueue(prefs);
    final exists = queued.any((e) =>
        e['type'] == 'person' &&
        e['id'] == person.id &&
        e['workspaceId'] == ws);
    if (!exists) {
      queued.add({'type': 'person', 'id': person.id, 'workspaceId': ws});
      await prefs.setString(queueKey, jsonEncode(queued));
    }
    if (_available) await flushQueue();
  }

  /// Push every queued write to Firestore, in queue order, then clear
  /// the queue. While offline the queue is left untouched so a later
  /// flush retries it. Entries that fail to push stay queued.
  static Future<void> flushQueue() async {
    final prefs = await SharedPreferences.getInstance();
    final queued = _readQueue(prefs);
    if (queued.isEmpty) return;
    if (!_available) return;
    final store = await QardStore.load();
    final remaining = <Map<String, dynamic>>[];
    for (final entry in queued) {
      final type = entry['type'] as String? ?? '';
      final id = entry['id'] as String? ?? '';
      final ws = entry['workspaceId'] as String? ?? '';
      var ok = true;
      try {
        if (type == 'loan') {
          final found = store.loans.where((l) => l.id == id).toList();
          if (found.isNotEmpty) await pushLoan(ws, found.first);
        } else if (type == 'person') {
          final found = store.persons.where((p) => p.id == id).toList();
          if (found.isNotEmpty) await pushPerson(ws, found.first);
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

  /// Initialise Firebase. Never throws: on failure the service stays
  /// unavailable and the app works offline.
  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await Firebase.initializeApp(options: firebaseOptions);
      _available = true;
    } catch (_) {
      // No Firebase platform plugin (flutter test), or init failed:
      // stay offline. The local store is the source of truth.
      _available = false;
    }
  }

  static CollectionReference<Map<String, dynamic>> _persons(
          String workspaceId) =>
      FirebaseFirestore.instance
          .collection('workspaces/$workspaceId/persons');

  static CollectionReference<Map<String, dynamic>> _loans(
          String workspaceId) =>
      FirebaseFirestore.instance.collection('workspaces/$workspaceId/loans');

  static CollectionReference<Map<String, dynamic>> _activity(
          String workspaceId) =>
      FirebaseFirestore.instance
          .collection('workspaces/$workspaceId/activity');

  /// Live persons for a workspace, mapped through [Person.fromJson].
  /// Empty stream while Firebase is unavailable.
  static Stream<List<Person>> personsStream(String workspaceId) {
    if (!_available) return Stream.value(const <Person>[]);
    return _persons(workspaceId).snapshots().map((s) =>
        s.docs.map((d) => Person.fromJson(d.data())).toList());
  }

  /// Live loans for a workspace, mapped through [Loan.fromJson].
  /// Empty stream while Firebase is unavailable.
  static Stream<List<Loan>> loansStream(String workspaceId) {
    if (!_available) return Stream.value(const <Loan>[]);
    return _loans(workspaceId).snapshots().map((s) =>
        s.docs.map((d) => Loan.fromJson(d.data())).toList());
  }

  /// Live activity events for a workspace, newest first.
  /// Empty stream while Firebase is unavailable.
  static Stream<List<ActivityEvent>> activityStream(String workspaceId) {
    if (!_available) return Stream.value(const <ActivityEvent>[]);
    return _activity(workspaceId)
        .orderBy('at', descending: true)
        .limit(200)
        .snapshots()
        .map((s) => s.docs
            .map((d) => ActivityEvent.fromJson(d.data()))
            .toList());
  }

  /// Write a person by document ID (same ID as local — retries are
  /// idempotent). No-op while Firebase is unavailable.
  static Future<void> pushPerson(String workspaceId, Person person) async {
    if (!_available) return;
    await _persons(workspaceId).doc(person.id).set(person.toJson());
  }

  /// Write a loan by document ID (same ID as local — retries are
  /// idempotent). No-op while Firebase is unavailable.
  static Future<void> pushLoan(String workspaceId, Loan loan) async {
    if (!_available) return;
    await _loans(workspaceId).doc(loan.id).set(loan.toJson());
  }

  /// Write an activity event by document ID. No-op while unavailable.
  static Future<void> pushActivity(
      String workspaceId, ActivityEvent event) async {
    if (!_available) return;
    await _activity(workspaceId).doc(event.id).set(event.toJson());
  }

  /// Create (or replace) the workspace document itself, keyed by the
  /// workspace ID. No-op while Firebase is unavailable.
  static Future<void> createWorkspace(Workspace workspace) async {
    if (!_available) return;
    await FirebaseFirestore.instance
        .doc('workspaces/${workspace.id}')
        .set(workspace.toJson());
  }

  /// Push the whole local store to a workspace (initial upload when
  /// a workspace is created, Task 23/24 migration). Writes by
  /// document ID, so re-running it never duplicates. Stored
  /// per-person totals go as recorded — never recomputed.
  static Future<void> pushAll(String workspaceId, QardStore store) async {
    if (!_available) return;
    for (final p in store.persons) {
      await pushPerson(workspaceId, p);
    }
    for (final l in store.loans) {
      await pushLoan(workspaceId, l);
    }
    for (final e in store.activity) {
      await pushActivity(workspaceId, e);
    }
  }

  /// Find a workspace by its access key. Null when Firebase is
  /// unavailable or no workspace carries that key.
  static Future<Workspace?> findWorkspaceByKey(String accessKey) async {
    if (!_available) return null;
    final snap = await FirebaseFirestore.instance
        .collection('workspaces')
        .where('accessKey', isEqualTo: accessKey)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    return Workspace.fromJson(snap.docs.first.data());
  }

  /// Called when a push notification arrives while the app is open.
  /// Set by the app (main.dart) — e.g. to open the Activity tab.
  static void Function()? onPushReceived;

  static bool _pushListenerSet = false;

  /// Register this device for push (Task 21): request permission,
  /// register with FCM, and store the registration target under
  /// `workspaces/{workspaceId}/members/{memberName}` so a server-side
  /// trigger can target it. No-op while Firebase is unavailable.
  ///
  /// firebase_messaging 17.x reports the Firebase Installation ID
  /// via [FirebaseMessaging.onRegistered] (the direct-send target);
  /// it is stored as `fcmTarget`.
  ///
  /// NOTE: the app only registers the target and builds the payload
  /// ([pushPayloadFor]). Actual delivery needs a server-side trigger
  /// (FCM / Cloud Functions or a Firestore trigger) — that is out of
  /// scope for this task and is listed as a follow-up, not assumed
  /// to exist.
  static Future<void> registerForPush(
      String workspaceId, String memberName) async {
    if (!_available) return;
    try {
      await FirebaseMessaging.instance.requestPermission();
      final targetFuture = FirebaseMessaging.instance.onRegistered.first;
      await FirebaseMessaging.instance.register();
      final target =
          await targetFuture.timeout(const Duration(seconds: 10));
      await FirebaseFirestore.instance
          .doc('workspaces/$workspaceId/members/$memberName')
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
      // Push is best-effort: permission denied, registration
      // timeout, or target unavailable must never break the app.
    }
  }
}
