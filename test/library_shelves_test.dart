import 'package:bookhive_mvp/core/router/app_routes.dart';
import 'package:bookhive_mvp/core/widgets/bookshelf.dart';
import 'package:bookhive_mvp/features/discovery/presentation/screens/book_details_screen.dart';
import 'package:bookhive_mvp/features/library/presentation/screens/reading_companion_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_app.dart';

final _dune = bookRow('dune', 'Dune', 'Frank Herbert');
final _emma = bookRow('emma', 'Emma', 'Jane Austen');
final _rebecca = bookRow('rebecca', 'Rebecca', 'Daphne du Maurier');

FakeServer _server({bool hasBooks = true}) => FakeServer({
      'profiles': [readerRow(me, 'Lina Noui')],
      'public_profiles': [
        readerRow(me, 'Lina Noui'),
        readerRow(nina, 'Nina Saadi'),
      ],
      'books': [_dune, _emma, _rebecca],
      'library_entries': [
        if (hasBooks) ...[
          shelfRow(_dune, 'currently_reading', page: 120),
          {
            ...shelfRow(_emma, 'completed', page: 300),
            'completed_at': '2026-02-14T10:00:00Z',
            'personal_rating': 4,
          },
          shelfRow(_rebecca, 'want_to_read'),
        ],
      ],
    });

void main() {
  group('Library shelves', () {
    testWidgets('should read each book out as one button', (tester) async {
      final handle = tester.ensureSemantics();
      await startApp(tester, _server(), route: AppRoutes.myLibrary);

      for (final label in [
        'Dune, by Frank Herbert, Page 120 of 300 · 40%',
        'Emma, by Jane Austen, Finished · Feb 14, 4 stars',
        'Rebecca, by Daphne du Maurier, Want to read',
      ]) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(isButton: true, hasTapAction: true),
          reason: label,
        );
      }
      handle.dispose();
    });

    testWidgets('should open a book being read on its reading page',
        (tester) async {
      await startApp(tester, _server(), route: AppRoutes.myLibrary);
      await tester.tap(find.byType(ShelfCover).first);
      await settle(tester);
      expect(find.byType(ReadingCompanionScreen), findsOneWidget);
    });

    testWidgets('should open a wanted book on its details page',
        (tester) async {
      await startApp(tester, _server(), route: AppRoutes.myLibrary);
      await scrollAndTap(tester, find.byType(ShelfCover).last);
      expect(find.byType(BookDetailsScreen), findsOneWidget);
    });

    testWidgets('should offer a place for a new book on every empty shelf',
        (tester) async {
      await startApp(
        tester,
        _server(hasBooks: false),
        route: AppRoutes.myLibrary,
      );
      expect(find.byType(ShelfAddSlot), findsNWidgets(3));
      await tester.tap(find.byType(ShelfAddSlot).first);
      await settle(tester);
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text('Dune'), findsWidgets);
    });

    for (final (shelf, title) in [
      ('reading', 'Dune'),
      ('finished', 'Emma'),
      ('wantToRead', 'Rebecca'),
    ]) {
      testWidgets('should remove a book from the $shelf shelf after asking',
          (tester) async {
        final server = _server();
        await startApp(tester, server, route: '/my-library/shelf/$shelf');
        expect(find.byTooltip('Remove'), findsNothing);

        await tester.tap(find.text('Edit list'));
        await settle(tester);
        await tester.tap(find.byTooltip('Remove'));
        await settle(tester);
        expect(server.rows('library_entries'), hasLength(3));

        await tester.tap(find.text('Remove').last);
        await settle(tester);
        expect(server.rows('library_entries'), hasLength(2));
        expect(find.text(title), findsNothing);
      });
    }

    testWidgets('should fit with very large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await startApp(tester, _server(), route: AppRoutes.myLibrary);
      await openPage(tester, '/my-library/shelf/reading');
      await openPage(tester, '/my-library/shelf/finished');
      await openPage(tester, AppRoutes.bookDetailsPath('dune'));
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Home should show new posts but never a spoiler', (tester) async {
    final server = _server();
    server.tables['community_posts'] = [
      for (final (id, text, hidden) in [
        ('p1', 'Who else loves Dune?', false),
        ('p2', 'Everybody survives', true),
        ('p3', 'I think ||the sister|| did it', false),
      ])
        {
          'id': id,
          'author_id': nina,
          'text': text,
          'is_spoiler': hidden,
          'created_at': '2026-01-01T10:00:00Z',
        },
    ];
    await startApp(tester, server);
    expect(find.text('Who else loves Dune?'), findsOneWidget);
    expect(find.textContaining('survives'), findsNothing);
    expect(find.textContaining('sister'), findsNothing);
  });
}
