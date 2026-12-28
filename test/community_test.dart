import 'package:bookhive_mvp/core/router/app_routes.dart';
import 'package:bookhive_mvp/core/widgets/post_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_app.dart';

FakeServer _server() => FakeServer({
      'profiles': [readerRow(me, 'Lina Noui')],
      'public_profiles': [readerRow(me, 'Lina Noui')],
      'books': [bookRow('dune', 'Dune', 'Frank Herbert')],
      'community_posts': [
        for (var i = 0; i < 8; i++)
          {
            'id': 'post$i',
            'author_id': me,
            'text': 'Post number $i',
            'tagged_book_id': i == 0 ? 'dune' : null,
            'is_spoiler': i == 0,
            'created_at': '2026-01-01T10:00:00Z',
          },
      ],
    });

Future<void> _openCommunity(WidgetTester tester, FakeServer server) async {
  await startApp(tester, server);
  await tester.tap(find.text('Community'));
  await settle(tester);
}

void main() {
  testWidgets('The add button should stay visible and off the last post',
      (tester) async {
    await _openCommunity(tester, _server());
    final button = find.byType(FloatingActionButton);
    final place = tester.getRect(button);

    for (var i = 0; i < 12; i++) {
      await tester.drag(
        find.byType(RefreshIndicator).hitTestable(),
        const Offset(0, -600),
      );
      await settle(tester);
    }
    expect(tester.getRect(button), place);
    final last = tester.getRect(find.byType(PostCard).last);
    expect(last.bottom, lessThanOrEqualTo(place.top));
  });

  testWidgets('A new post can tag a book', (tester) async {
    final server = _server();
    await _openCommunity(tester, server);
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);

    expect(find.text('Blur selected text'), findsOneWidget);
    expect(find.byType(Switch), findsNothing);

    await tester.enterText(find.byType(TextField).last, 'Hello hive');
    await tester.tap(find.text('Tag a book'));
    await settle(tester);
    await tester.tap(find.widgetWithText(ListTile, 'Dune').last);
    await settle(tester);
    await tester.tap(find.text('Post to the hive'));
    await settle(tester);
    final row = server.rows('community_posts').last;
    expect(row['text'], 'Hello hive');
    expect(row['tagged_book_id'], 'dune');
    expect(row['is_spoiler'], isNot(true));
  });

  testWidgets('Editing an old post should keep its tag and spoiler setting',
      (tester) async {
    final server = _server();
    await startApp(tester, server, route: AppRoutes.postDetailsPath('post0'));
    await tester.tap(find.byIcon(Icons.more_horiz_rounded).first);
    await settle(tester);
    await tester.tap(find.text('Edit post'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'New words');
    await tester.tap(find.text('Save changes'));
    await settle(tester);

    final row = server.rows('community_posts').first;
    expect(row['text'], 'New words');
    expect(row['tagged_book_id'], 'dune');
    expect(row['is_spoiler'], isTrue);
  });
}
