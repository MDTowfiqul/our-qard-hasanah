import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models.dart';
import 'activity.dart';
import 'workspace.dart';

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
}
