import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bookhive_mvp/app.dart';
import 'package:bookhive_mvp/core/database/db_helper.dart';
import 'package:bookhive_mvp/core/localization/locale_cubit.dart';
import 'package:bookhive_mvp/core/models/return_result.dart';
import 'package:bookhive_mvp/core/services/service_locator.dart';
import 'package:bookhive_mvp/core/widgets/my_confirmation_dialog.dart';
import 'package:bookhive_mvp/core/widgets/my_progress_button.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await ServiceLocator.setup();
  });

  test('ReturnResult creates success and error payloads cleanly', () {
    const ok = ReturnResult<int>.ok(message: 'Saved', data: 42);
    const err = ReturnResult<int>.error('Failed');

    expect(ok.success, isTrue);
    expect(ok.message, 'Saved');
    expect(ok.data, 42);

    expect(err.success, isFalse);
    expect(err.message, 'Failed');
    expect(err.data, isNull);
  });

  test('Local database starts without sample content', () {
    final db = DbHelper.instance;

    expect(db.readers, isEmpty);
    expect(db.books, isEmpty);
    expect(db.libraryEntries, isEmpty);
    expect(db.listings, isEmpty);
    expect(db.posts, isEmpty);
    expect(db.notifications, isEmpty);
  });

  test('LocaleCubit switches between en, fr, and ar', () async {
    SharedPreferences.setMockInitialValues({});
    final cubit = LocaleCubit();
    expect(cubit.state.languageCode, 'en');

    await cubit.setLocale(const Locale('fr'));
    expect(cubit.state.languageCode, 'fr');

    await cubit.setLocale(const Locale('ar'));
    expect(cubit.state.languageCode, 'ar');
    await cubit.close();
  });

  testWidgets('BookHiveApp renders Welcome screen in English by default',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const BookHiveApp());
    await tester.pumpAndSettle();

    expect(find.text('Create an account'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
  });

  testWidgets('BookHiveApp renders Arabic RTL when locale is ar',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'bookhive_locale_code': 'ar'});
    await tester.pumpWidget(const BookHiveApp());
    await tester.pumpAndSettle();

    expect(find.text('إنشاء حساب'), findsOneWidget);
    expect(find.text('تسجيل الدخول'), findsOneWidget);
  });

  testWidgets('MyProgressButton disables and shows spinner during async work',
      (WidgetTester tester) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MyProgressButton(
            label: 'Save',
            onPressedAsync: () async {
              calls++;
              await Future<void>.delayed(const Duration(milliseconds: 80));
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.text('Save'), findsOneWidget);
  });

  testWidgets('MyConfirmationDialog returns true when confirmed',
      (WidgetTester tester) async {
    bool? confirmed;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                confirmed = await MyConfirmationDialog.show(
                  context,
                  title: 'Delete item?',
                  message: 'Are you sure?',
                  confirmLabel: 'Delete',
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Delete item?'), findsOneWidget);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(confirmed, isTrue);
  });
}
