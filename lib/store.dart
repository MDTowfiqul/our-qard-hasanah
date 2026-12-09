import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Local store: one JSON document under SharedPreferences key
/// `qard-hasanah-v1`, shape `{version: 1, persons: [...], loans: [...]}`.
/// Same pattern as Our OS (`myos-v1`). No server, no account (Phase 1).
class QardStore {
  QardStore({required this.persons, required this.loans});

  static const String storageKey = 'qard-hasanah-v1';

  List<Person> persons;
  List<Loan> loans;

  static Future<QardStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null) return QardStore(persons: [], loans: []);
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      if (data['version'] != 1) return QardStore(persons: [], loans: []);
      final persons = (data['persons'] as List)
          .map((e) => Person.fromJson(e as Map<String, dynamic>))
          .toList();
      final loans = (data['loans'] as List)
          .map((e) => Loan.fromJson(e as Map<String, dynamic>))
          .toList();
      return QardStore(persons: persons, loans: loans);
    } catch (_) {
      // Corrupt JSON: fall back to empty lists, do not crash.
      return QardStore(persons: [], loans: []);
    }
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

  String exportJson() => jsonEncode({
        'version': 1,
        'persons': persons.map((e) => e.toJson()).toList(),
        'loans': loans.map((e) => e.toJson()).toList(),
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
      persons = newPersons;
      loans = newLoans;
      return true;
    } catch (_) {
      return false;
    }
  }
}
