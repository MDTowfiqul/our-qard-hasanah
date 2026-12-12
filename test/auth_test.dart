// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:qard_hasanah/auth/auth_service.dart';
import 'package:qard_hasanah/contacts.dart';
import 'package:qard_hasanah/main.dart';
import 'package:qard_hasanah/models.dart';
import 'package:qard_hasanah/seed.dart';
import 'package:qard_hasanah/store.dart';

import 'fakes.dart';

const _user = AuthUser(
  uid: 'u1',
  email: 'towfiq@example.com',
  displayName: 'Towfiqul',
);

void main() {
  testWidgets('signed out shows only the login page, no data', (tester) async {
    SharedPreferences.setMockInitialValues({'qard-hasanah-onboarded': true});
    await tester.pumpWidget(
      QardHasanahApp(
        auth: FakeAuthService(),
        workspaces: FakeWorkspaceService(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Google দিয়ে সাইন ইন করুন'), findsOneWidget);
    expect(find.text('সাইন ইন করুন'), findsOneWidget);
    // No borrower data, no nav.
    expect(find.text('তানভীর রবিন'), findsNothing);
    expect(find.text('হোম'), findsNothing);
    expect(find.byTooltip('যোগ করুন'), findsNothing);
  });

  testWidgets('signing in with no workspace shows the setup choices', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'qard-hasanah-onboarded': true});
    await tester.pumpWidget(
      QardHasanahApp(
        auth: FakeAuthService(_user),
        workspaces: FakeWorkspaceService(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('নিজের জন্য ব্যবহার করুন'), findsOneWidget);
    expect(find.text('দল তৈরি করুন'), findsWidgets);
    expect(find.text('দলে যোগ দিন'), findsWidgets);
  });

  testWidgets('personal space starts fresh and empty (no seed data)', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'qard-hasanah-onboarded': true});
    await tester.pumpWidget(
      QardHasanahApp(
        auth: FakeAuthService(_user),
        workspaces: FakeWorkspaceService(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('আমার হিসাব শুরু করুন'));
    await tester.pumpAndSettle();
    expect(find.text('হোম'), findsOneWidget);
    // Fresh = empty: none of the sample borrowers.
    await tester.tap(find.byIcon(Icons.people_outlined));
    await tester.pumpAndSettle();
    expect(find.text('তানভীর রবিন'), findsNothing);
  });

  testWidgets('importing the sample backup into a fresh space works', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'qard-hasanah-onboarded': true});
    final sample = QardStore(
      persons: seedPersons(),
      loans: seedLoans(),
    ).exportJson();
    await tester.pumpWidget(
      QardHasanahApp(
        auth: FakeAuthService(_user),
        workspaces: FakeWorkspaceService(),
      ),
    );
    await tester.pumpAndSettle();
    // Enable the import toggle and paste the sample JSON.
    await tester.scrollUntilVisible(find.byType(Switch), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, sample);
    await tester.scrollUntilVisible(find.text('আমার হিসাব শুরু করুন'), -200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('আমার হিসাব শুরু করুন'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.people_outlined));
    await tester.pumpAndSettle();
    expect(find.text('তানভীর রবিন'), findsOneWidget);
  });

  testWidgets('joining with a wrong key reports not found', (tester) async {
    SharedPreferences.setMockInitialValues({'qard-hasanah-onboarded': true});
    await tester.pumpWidget(
      QardHasanahApp(
        auth: FakeAuthService(_user),
        workspaces: FakeWorkspaceService([testGroupWorkspace(uid: 'u9')]),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('যোগ দিন'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.enterText(find.widgetWithText(TextField, 'চাবি'), 'ZZZZZZ');
    await tester.tap(find.text('যোগ দিন'));
    await tester.pumpAndSettle();
    expect(find.textContaining('পাওয়া যায়নি'), findsOneWidget);
  });

  test('person private split: public doc carries no private fields', () {
    final p = Person(
      id: 'b1',
      ordinalLabel: '১ম ব্যক্তি',
      name: 'তানভীর রবিন',
      status: 'Done',
      phone: '01712345678',
      fatherOrHusbandName: 'পিতা',
      expenseCategory: 'চিকিৎসা',
      witnessName: 'সাক্ষী',
      witnessPhone: '01812345678',
      presentAddress: 'চট্টগ্রাম',
      permanentAddress: 'কুমিল্লা',
      totalTaka: 3500,
      roles: {'borrower'},
      created: 1,
      whatsapp: '01712345678',
      messenger: 'tanvir.robin',
      telegram: '@tanvir',
    );
    final public = p.toPublicJson();
    for (final key in [
      'phone',
      'fatherOrHusbandName',
      'witnessName',
      'witnessPhone',
      'presentAddress',
      'permanentAddress',
      'whatsapp',
      'messenger',
      'telegram',
    ]) {
      expect(public.containsKey(key), isFalse, reason: key);
    }
    expect(public['name'], 'তানভীর রবিন');
    expect(public['totalTaka'], 3500);

    // Non-admin merge: private absent -> fields empty.
    final memberView = Person.fromSplit(public);
    expect(memberView.phone, '');
    expect(memberView.whatsapp, '');
    expect(memberView.hasPrivateDetails, isFalse);

    // Admin merge: full record restored.
    final adminView = Person.fromSplit(public, p.toPrivateJson());
    expect(adminView.phone, '01712345678');
    expect(adminView.whatsapp, '01712345678');
    expect(adminView.messenger, 'tanvir.robin');
    expect(adminView.telegram, '@tanvir');
    expect(adminView.permanentAddress, 'কুমিল্লা');
    expect(adminView.totalTaka, 3500);
  });

  test('contact normalization: numbers, usernames, and URLs', () {
    expect(telUrl('01712-345678'), 'tel:01712345678');
    expect(telUrl(''), isNull);
    // Bangladeshi local number gains the 880 country code.
    expect(whatsAppUrl('01712345678'), 'https://wa.me/8801712345678');
    expect(whatsAppUrl('+880 1712-345678'), 'https://wa.me/8801712345678');
    expect(
      whatsAppUrl('https://wa.me/8801712345678'),
      'https://wa.me/8801712345678',
    );
    expect(whatsAppUrl(''), isNull);
    expect(messengerUrl('tanvir.robin'), 'https://m.me/tanvir.robin');
    expect(
      messengerUrl('https://www.facebook.com/tanvir.robin'),
      'https://m.me/tanvir.robin',
    );
    expect(messengerUrl('01712345678'), 'https://m.me/01712345678');
    expect(telegramUrl('@tanvir_robin'), 'https://t.me/tanvir_robin');
    expect(
      telegramUrl('https://t.me/tanvir_robin'),
      'https://t.me/tanvir_robin',
    );
    expect(telegramUrl('ab'), isNull);
    expect(telegramUrl(''), isNull);
  });

  test('firestore rules require auth and keep private admin-only', () {
    // CI runs tests from the scaffolded app/ dir, where firestore.rules
    // sits one level up (repo root); locally it is in the cwd.
    final rulesFile = File('firestore.rules').existsSync()
        ? File('firestore.rules')
        : File('../firestore.rules');
    final rules = rulesFile.readAsStringSync();
    expect(rules, contains('request.auth != null'));
    expect(rules, contains('match /private/{docId}'));
    expect(rules, contains('allow read, write: if isAdmin(workspaceId)'));
    expect(rules, contains('allow delete: if isAdmin(workspaceId)'));
    expect(rules, contains('match /users/{uid}'));
    expect(rules, contains('match /inviteKeys/{key}'));
    // No open rules left from the pre-auth era.
    expect(rules.contains('allow read, create, update: if true'), isFalse);
    expect(rules.contains('allow read: if true'), isFalse);
  });
}
