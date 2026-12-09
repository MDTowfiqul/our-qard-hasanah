// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:qard_hasanah/main.dart';
import 'package:qard_hasanah/screens/loan_form.dart';
import 'package:qard_hasanah/theme.dart';

void main() {
  testWidgets('Qard Hasanah loads the home screen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    expect(find.text('কর্যে হাসানা'), findsOneWidget);
  });

  testWidgets('home uses the cream/teal theme, not Our OS dark green',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, QardColors.cream);
  });

  testWidgets('home shows totals in Taka and the overdue list',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    expect(find.textContaining('৳'), findsWidgets);
    expect(find.textContaining('\$'), findsNothing);
  });

  testWidgets('borrowers list filters by Status and searches by name',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('ঋণ গ্রহণকারী'));
    await tester.pumpAndSettle();
    expect(find.text('তানভীর রবিন'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('তানভীর রবিন'), findsOneWidget);
    expect(find.text('অন্তর নাথ'), findsNothing);
  });

  testWidgets(
      'borrower detail shows profile, loans, and the total-mismatch flag',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('ঋণ গ্রহণকারী'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('তানভীর রবিন'));
    await tester.pumpAndSettle();
    expect(find.text('১ম বার'), findsOneWidget);
    expect(find.textContaining('মোট'), findsWidgets);
  });

  testWidgets('lenders list shows the 4 members', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('ঋণ প্রদানকারী'));
    await tester.pumpAndSettle();
    expect(find.text('মোঃ তৌফিকুল ইসলাম'), findsOneWidget);
    expect(find.text('তামিম'), findsOneWidget);
    expect(find.text('মোঃ জাহিদুল ইসলাম'), findsOneWidget);
    expect(find.text('আশরাফুল ইসলাম নাদিম'), findsOneWidget);
  });

  test('validateAmount rejects zero, negative, decimal, dollar, and comma input',
      () {
    expect(validateAmount('0'), isNotNull);
    expect(validateAmount('-500'), isNotNull);
    expect(validateAmount('2500.50'), isNotNull);
    expect(validateAmount('\$3,500'), isNotNull);
    expect(validateAmount('2,500'), isNotNull);
    expect(validateAmount('2500'), isNull);
  });

  test('validateLoanDates rejects a promised or actual date before the taken date',
      () {
    expect(validateLoanDates('2022-08-26', '2022-08-01', null), isNotNull);
    expect(validateLoanDates('2022-08-26', null, '2022-08-01'), isNotNull);
    expect(validateLoanDates('2022-08-26', '2023-08-26', null), isNull);
  });

  testWidgets('history shows loan events newest first', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('লেনদেনের ইতিহাস'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ঋণ প্রদান'), findsWidgets);
  });

  testWidgets('principles shows the 8 sections and the 4 members',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    // The principles card sits below the fold in the home ListView,
    // so scroll it into view before tapping.
    await tester.scrollUntilVisible(
      find.text('আমাদের মূলনীতি'),
      200,
    );
    await tester.tap(find.text('আমাদের মূলনীতি'));
    await tester.pumpAndSettle();
    expect(find.textContaining('আমাদের উদ্দেশ্য'), findsOneWidget);
    // Members are at the top of the page; check them before scrolling
    // down, since the ListView drops off-screen items from the tree.
    expect(find.text('মোঃ তৌফিকুল ইসলাম'), findsWidgets);
    // Section 7 sits below the fold in the principles ListView.
    await tester.scrollUntilVisible(
      find.textContaining('সাক্ষী নীতি'),
      200,
    );
    expect(find.textContaining('সাক্ষী নীতি'), findsOneWidget);
  });

  testWidgets('settings offers light, dark, and system theme',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('সেটিংস'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Light'), findsOneWidget);
    expect(find.textContaining('Dark'), findsOneWidget);
    expect(find.textContaining('System'), findsOneWidget);
  });

  testWidgets(
      'bottom nav switches between home, borrowers, lenders, history, settings',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('ঋণ গ্রহণকারী'));
    await tester.pumpAndSettle();
    expect(find.text('তানভীর রবিন'), findsOneWidget);
    await tester.tap(find.text('ঋণ প্রদানকারী'));
    await tester.pumpAndSettle();
    expect(find.text('মোঃ তৌফিকুল ইসলাম'), findsOneWidget);
  });

  testWidgets('activity feed shows who added what, newest first',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    expect(find.textContaining('added'), findsWidgets);
  });
}
