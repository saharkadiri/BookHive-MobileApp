import 'dart:async';

import 'package:bookhive_mvp/core/services/fcm_service.dart';
import 'package:bookhive_mvp/features/discovery/presentation/screens/book_details_screen.dart';
// Comes with firebase_core, made for tests like these.
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_app.dart';

void main() {
  testWidgets('an alert that opened the closed app opens its page',
      (tester) async {
    final dune = bookRow('b1', 'Dune', 'Frank Herbert');
    await startApp(
      tester,
      FakeServer({
        'books': [dune],
        'profiles': [readerRow(me, 'Lina Noui')],
      }),
    );
    expect(find.byType(BookDetailsScreen), findsNothing);

    setupFirebaseCoreMocks();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/firebase_messaging'),
      (call) => switch (call.method) {
        'Messaging#getInitialMessage' => Future.value({
            'messageId': 'm1',
            'data': {'type': 'bookCommented', 'target_book_id': 'b1'},
          }),
        // The reader leaves the permission question open.
        'Messaging#requestPermission' => Completer<Object?>().future,
        _ => Future<Object?>.value(),
      },
    );
    unawaited(FcmService.start());
    await settle(tester);

    expect(find.byType(BookDetailsScreen), findsOneWidget);
  });
}
