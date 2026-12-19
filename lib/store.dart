import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'sync/activity.dart';

/// Local store: one JSON document per workspace under
/// SharedPreferences key `qard-hasanah-v2-<workspaceId>`, shape
/// `{version: 1, persons: [...], loans: [...], activity: [...]}` —
/// the same shape as the single-file backup JSON, so export/import
/// is a straight copy. Persons are stored merged (public + private);
/// on non-admin devices the private fields simply never arrive.
///
/// The pre-auth single store lived under `qard-hasanah-v1`; it is
/// read once via [loadLegacy] so existing on-device data can be
/// offered for import into a workspace — never silently discarded
/// or auto-uploaded.
class QardStore {
  QardStore({
    required this.persons,
    required this.loans,
    List<ActivityEvent>? activity,
    List<String>? historyTitles,
    this.storageKey = legacyStorageKey,
  }) : activity = activity ?? [],
       historyTitles = historyTitles ?? [];

  static const String legacyStorageKey = 'qard-hasanah-v1';
  static String keyForWorkspace(String workspaceId) =>
      'qard-hasanah-v2-$workspaceId';

  final String storageKey;

  List<Person> persons;
  List<Loan> loans;
  // Local activity feed (Task 17). Capped at 200 events, oldest dropped.
  List<ActivityEvent> activity;

  /// Pre-app transaction titles carried by an imported backup
  /// (v1.0.2) — the Notion-era timeline shown as 'Earlier
  /// transactions'. Mirrors the workspace doc field of the same
  /// name; empty for a brand-new workspace.
  List<String> historyTitles;

  static List<String> _titlesFromJson(Object? raw) {
    if (raw is! List) return [];
    return raw
        .whereType<String>()
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  static Future<QardStore> load({String? workspaceId}) async {
    final key = workspaceId == null
        ? legacyStorageKey
        : keyForWorkspace(workspaceId);
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) {
      return QardStore(persons: [], loans: [], storageKey: key);
    }
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      if (data['version'] != 1) {
        return QardStore(persons: [], loans: [], storageKey: key);
      }
      final persons = (data['persons'] as List)
          .map((e) => Person.fromJson(e as Map<String, dynamic>))
          .toList();
      final loans = (data['loans'] as List)
          .map((e) => Loan.fromJson(e as Map<String, dynamic>))
          .toList();
      final activityJson = data['activity'];
      final activity = activityJson is List
          ? activityJson
                .map((e) => ActivityEvent.fromJson(e as Map<String, dynamic>))
                .toList()
          : <ActivityEvent>[];
      return QardStore(
        persons: persons,
        loans: loans,
        activity: activity,
        historyTitles: _titlesFromJson(data['historyTitles']),
        storageKey: key,
      );
    } catch (_) {
      // Corrupt JSON: fall back to empty lists, do not crash.
      return QardStore(persons: [], loans: [], storageKey: key);
    }
  }

  /// The pre-auth on-device store, if it holds anything. Offered
  /// for import during workspace setup; null when empty/absent.
  static Future<QardStore?> loadLegacy() async {
    final store = await load();
    if (store.persons.isEmpty && store.loans.isEmpty) return null;
    return store;
  }

  static Future<void> clearLegacy() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(legacyStorageKey);
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, exportJson());
  }

  /// Replace by `id`, else append — the idempotency that prevents
  /// double-save duplicates.
  void upsertPerson(Person p) {
    final i = persons.indexWhere((e) => e.id == p.id);
    if (i >= 0) {
      persons[i] = p;
    } else {
      persons.add(p);
    }
  }

  void upsertLoan(Loan l) {
    final i = loans.indexWhere((e) => e.id == l.id);
    if (i >= 0) {
      loans[i] = l;
    } else {
      loans.add(l);
    }
  }

  void deleteLoan(String id) {
    loans.removeWhere((e) => e.id == id);
  }

  void deletePerson(String id) {
    persons.removeWhere((e) => e.id == id);
    loans.removeWhere((e) => e.personId == id);
  }

  /// Append an activity event, dropping the oldest once past 200.
  void appendActivity(ActivityEvent e) {
    activity.add(e);
    while (activity.length > 200) {
      activity.removeAt(0);
    }
  }

  String exportJson() => jsonEncode({
    'version': 1,
    'persons': persons.map((e) => e.toJson()).toList(),
    'loans': loans.map((e) => e.toJson()).toList(),
    'activity': activity.map((e) => e.toJson()).toList(),
    if (historyTitles.isNotEmpty) 'historyTitles': historyTitles,
  });

  /// Replace state on success; return false on failure without
  /// touching existing state.
  bool importJson(String json) {
    try {
      final data = jsonDecode(json) as Map<String, dynamic>;
      if (data['version'] != 1) return false;
      final personsJson = data['persons'];
      final loansJson = data['loans'];
      if (personsJson is! List || loansJson is! List) return false;
      final newPersons = personsJson
          .map((e) => Person.fromJson(e as Map<String, dynamic>))
          .toList();
      final newLoans = loansJson
          .map((e) => Loan.fromJson(e as Map<String, dynamic>))
          .toList();
      final activityJson = data['activity'];
      final newActivity = activityJson is List
          ? activityJson
                .map((e) => ActivityEvent.fromJson(e as Map<String, dynamic>))
                .toList()
          : <ActivityEvent>[];
      persons = newPersons;
      loans = newLoans;
      activity = newActivity;
      historyTitles = _titlesFromJson(data['historyTitles']);
      return true;
    } catch (_) {
      return false;
    }
  }
}
