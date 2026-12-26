import 'dart:convert';

import 'package:bookhive_mvp/core/router/app_routes.dart';
import 'package:bookhive_mvp/core/services/profile_cache.dart';
import 'package:bookhive_mvp/core/widgets/bookhive_artwork.dart';
import 'package:bookhive_mvp/core/widgets/hive_app_bar.dart';
import 'package:bookhive_mvp/core/widgets/paper.dart';
import 'package:bookhive_mvp/core/widgets/reader_photo.dart';
import 'package:bookhive_mvp/features/auth/logic/auth_bloc.dart';
import 'package:bookhive_mvp/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:bookhive_mvp/features/auth/presentation/screens/login_screen.dart';
import 'package:bookhive_mvp/features/auth/presentation/screens/welcome_screen.dart';
import 'package:bookhive_mvp/core/models/user_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_app.dart';

final _pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

FakeServer _server({String phone = '0551234567'}) => FakeServer({
      'profiles': [
        {...readerRow(me, 'Lina Noui'), 'bio': 'Tea first.', 'phone': phone},
      ],
      'public_profiles': [readerRow(me, 'Lina Noui')],
      'books': [bookRow('dune', 'Dune', 'Frank Herbert')],
      'library_entries': [
        {
          ...shelfRow(
              bookRow('dune', 'Dune', 'Frank Herbert'), 'currently_reading'),
          'reading_notes': [
            {
              'id': 'note',
              'book_id': 'dune',
              'text': 'Fear is the mind-killer',
              'is_shared': false,
              'created_at': '2026-01-01T10:00:00Z',
            },
          ],
        },
      ],
      'reading_notes': [
        {'id': 'note', 'user_id': me, 'book_id': 'dune', 'is_shared': false},
      ],
    });

Finder _field(String label) => find.descendant(
      of: find.bySemanticsLabel(RegExp('^$label')),
      matching: find.byType(TextFormField),
    );

void main() {
  group('My profile', () {
    testWidgets('should show the logo on top and the username on the card',
        (tester) async {
      await startApp(tester, _server());
      await tester.tap(find.text('Profile'));
      await settle(tester);

      final name = find.textContaining('@lina.noui');
      expect(name, findsOneWidget);
      expect(
        find.descendant(of: find.byType(ReaderCard), matching: name),
        findsOneWidget,
      );
      expect(find.byType(BookHiveBrandMark).hitTestable(), findsOneWidget);
    });

    testWidgets('should be complete without internet and reload with it',
        (tester) async {
      final server = _server();
      await startApp(tester, server);
      server.isOffline = true;
      await startApp(tester, server, restart: true);
      await tester.tap(find.text('Profile'));
      await settle(tester);

      Finder onCard(String text) => find.descendant(
            of: find.byType(ReaderCard),
            matching: find.textContaining(text),
          );
      expect(onCard('Lina Noui'), findsOneWidget);
      expect(onCard('Algiers'), findsOneWidget);
      expect(onCard('Tea first.'), findsOneWidget);
      expect(find.textContaining('@lina.noui'), findsOneWidget);

      await wait(tester, 40);
      expect(onCard('Tea first.'), findsOneWidget);

      server.rows('profiles').first['bio'] = 'Coffee now.';
      server.isOffline = false;
      await wait(tester, 25);
      expect(onCard('Coffee now.'), findsOneWidget);
    });

    testWidgets('should be forgotten after logging out', (tester) async {
      await startApp(tester, _server());
      final auth = tester.element(find.byType(HiveAppBar).first);
      auth.read<AuthBloc>().add(const AuthLogoutRequested());
      await settle(tester);

      expect(find.byType(WelcomeScreen), findsOneWidget);
      await tester.runAsync(() async {
        expect(await ProfileCache().read(me), isNull);
      });
    });

    testWidgets('should keep its picture, for this account only',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.runAsync(() async {
        final cache = ProfileCache(
          MockClient((_) async => http.Response.bytes(_pixel, 200)),
        );
        const user = UserModel(
          id: me,
          fullName: 'Lina Noui',
          username: 'lina',
          email: '',
          phone: '',
          avatarUrl: 'https://example.com/lina.png',
        );
        await cache.save(user);
        expect((await cache.read(me))!.avatarUrl, startsWith('data:image/png'));
        expect(await cache.read(nina), isNull);

        await cache.save(user.copyWith(avatarUrl: 'https://example.com/2.png'));
        expect((await cache.read(me))!.avatarUrl, startsWith('data:image/png'));
      });
      final saved = await ProfileCache().read(me);
      await tester.pumpWidget(MaterialApp(
        home: ReaderPhoto(
          url: saved!.avatarUrl!,
          size: 40,
          placeholder: const Text('LN'),
        ),
      ));
      await settle(tester);
      expect(find.text('LN'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an old phone number should not block other changes',
        (tester) async {
      final server = _server(phone: '12345678');
      await startApp(tester, server);
      await tester.tap(find.text('Profile'));
      await settle(tester);
      await tester.tap(find.text('Edit profile'));
      await settle(tester);

      await tester.enterText(_field('City'), 'Oran');
      await scrollAndTap(tester, find.text('Save profile'));
      expect(server.rows('profiles').first['city'], 'Oran');

      await tester.tap(find.text('Edit profile'));
      await settle(tester);
      await tester.enterText(_field('Phone'), '0851234567');
      await scrollAndTap(tester, find.text('Save profile'));
      expect(find.textContaining('Algerian number'), findsOneWidget);
      expect(server.rows('profiles').first['phone'], '12345678');
    });
  });

  group('Signing up', () {
    Future<void> signUp(
      WidgetTester tester,
      List<Map<String, dynamic>> identities,
    ) async {
      final server = _server()
        ..functions['signup'] = (() => {
              ...FakeServer.session()['user'] as Map<String, dynamic>,
              'identities': identities,
            });
      await startApp(tester, server, isSignedIn: false);
      await openPage(tester, AppRoutes.signUp);
      await tester.enterText(_field('Full name'), 'Lina Noui');
      await tester.enterText(_field('Email'), 'lina@example.com');
      await tester.enterText(_field('Password'), 'secret123');
      await tester.enterText(_field('Confirm'), 'secret123');
      await scrollAndTap(tester, find.text('Create an account').last);
    }

    testWidgets('with a known email should offer to log in or reset',
        (tester) async {
      await signUp(tester, const []);
      expect(
        find.text('An account with this email already exists.'),
        findsOneWidget,
      );
      expect(find.text('Resend confirmation email'), findsNothing);

      await scrollAndTap(tester, find.text('Reset the password'));
      expect(find.byType(ForgotPasswordScreen), findsOneWidget);
      expect(find.text('lina@example.com'), findsWidgets);
      await tester.binding.handlePopRoute();
      await settle(tester);

      await scrollAndTap(tester, find.text('Log in').first);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('lina@example.com'), findsWidgets);
    });

    testWidgets('with an unconfirmed email should offer a new email',
        (tester) async {
      await signUp(tester, const [
        {
          'id': me,
          'identity_id': me,
          'user_id': me,
          'provider': 'email',
          'identity_data': <String, dynamic>{},
          'created_at': '2026-01-01T10:00:00Z',
          'last_sign_in_at': '2026-01-01T10:00:00Z',
        },
      ]);
      expect(find.textContaining('already exists'), findsNothing);
      expect(find.text('Resend confirmation email'), findsOneWidget);
    });
  });

  group('Posting a note', () {
    Future<void> post(WidgetTester tester, FakeServer server) async {
      await startApp(tester, server, route: AppRoutes.myNotes);
      await tester.tap(find.byIcon(Icons.more_horiz_rounded).first);
      await settle(tester);
      await tester.tap(find.text('Post to the community'));
      await settle(tester);
    }

    testWidgets('should share it, and keep the post when private again',
        (tester) async {
      final server = _server();
      await post(tester, server);

      expect(server.rows('community_posts'), hasLength(1));
      expect(server.rows('reading_notes').first['is_shared'], isTrue);
      expect(find.textContaining('Fear is the mind-killer'), findsOneWidget);
      expect(find.byIcon(Icons.public_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.more_horiz_rounded).first);
      await settle(tester);
      await tester.tap(find.text('Make private'));
      await settle(tester);
      expect(server.rows('reading_notes').first['is_shared'], isFalse);
      expect(server.rows('community_posts'), hasLength(1));
      expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
    });

    testWidgets('should leave it private when posting fails', (tester) async {
      final server = _server();
      await startApp(tester, server, route: AppRoutes.myNotes);
      server.isOffline = true;
      await tester.tap(find.byIcon(Icons.more_horiz_rounded).first);
      await settle(tester);
      await tester.tap(find.text('Post to the community'));
      await settle(tester);

      expect(server.rows('community_posts'), isEmpty);
      expect(server.rows('reading_notes').first['is_shared'], isFalse);
      expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
    });
  });
}
