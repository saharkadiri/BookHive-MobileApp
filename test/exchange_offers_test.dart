import 'dart:convert';

import 'package:bookhive_mvp/core/database/db_helper.dart';
import 'package:bookhive_mvp/core/localization/listing_localization.dart';
import 'package:bookhive_mvp/core/models/exchange_proposal_model.dart';
import 'package:bookhive_mvp/features/auth/data/auth_repository.dart';
import 'package:bookhive_mvp/features/auth/logic/auth_bloc.dart';
import 'package:bookhive_mvp/features/notifications/data/notification_repository.dart';
import 'package:bookhive_mvp/features/notifications/logic/notifications_bloc.dart';
import 'package:bookhive_mvp/features/store/data/exchange_repository.dart';
import 'package:bookhive_mvp/features/store/logic/exchange_cubit.dart';
import 'package:bookhive_mvp/features/store/presentation/screens/exchange_proposal_screen.dart';
import 'package:bookhive_mvp/features/store/presentation/screens/exchange_proposals_screen.dart';
import 'package:bookhive_mvp/l10n/app_localizations.dart';
import 'package:bookhive_mvp/l10n/app_localizations_en.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _reader = 'a0000000-0000-0000-0000-000000000002';
const _owner = 'a0000000-0000-0000-0000-000000000001';

Map<String, dynamic> _offer(String id, {String? bookId, String? title}) => {
      'id': id,
      'listing_id': 'listing',
      'owner_id': _owner,
      'proposer_id': _reader,
      'offered_book_id': bookId,
      'offered_book_title': title,
      'offered_condition': null,
      'offered_format': null,
      'message': 'Swap?',
      'handover': '',
      'status': 'pending',
      'created_at': '2026-01-01T10:00:00Z',
    };

/// Answers like the database does after an older layout was upgraded.
Future<SupabaseClient> _client(
  List<Map<String, dynamic>> offers,
  List<Uri> requests,
) async {
  final client = SupabaseClient(
    'http://localhost',
    'key',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
    httpClient: MockClient((request) async {
      requests.add(request.url);
      final rows = switch (request.url.pathSegments.last) {
        'exchange_proposals' => offers,
        'marketplace_listings' => [
            {
              'id': 'listing',
              'book_id': 'wanted',
              'condition': 'Good',
              'book_format': 'Paperback',
            },
          ],
        'books' => [
            {'id': 'wanted', 'title': 'Nedjma', 'author': 'Kateb Yacine'},
            {'id': 'dune', 'title': 'Dune', 'author': 'Frank Herbert'},
          ],
        'public_profiles' => [
            {'id': _owner, 'full_name': 'Amel Old'},
            {'id': _reader, 'full_name': 'Samir Old'},
          ],
        _ => const <Map<String, dynamic>>[],
      };
      return http.Response(
        jsonEncode(rows),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
        request: request,
      );
    }),
  );
  String part(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  final expires = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
  await client.auth.setInitialSession(jsonEncode({
    'access_token':
        '${part({'alg': 'HS256'})}.${part({'sub': _reader, 'exp': expires})}.x',
    'token_type': 'bearer',
    'expires_in': 3600,
    'refresh_token': 'refresh',
    'user': {
      'id': _reader,
      'aud': 'authenticated',
      'app_metadata': <String, dynamic>{},
      'user_metadata': <String, dynamic>{},
      'created_at': '2026-01-01T10:00:00Z',
    },
  }));
  return client;
}

void main() {
  final l10n = AppLocalizationsEn();
  final offers = [
    _offer('linked', bookId: 'dune', title: ' Dune '),
    _offer('typed', title: ' Emma '),
    _offer('unknown'),
  ];

  test('Old offers without a linked book are still listed', () async {
    final requests = <Uri>[];
    final proposals = await ExchangeRepository(await _client(offers, requests))
        .fetchProposals();

    expect(proposals.map((p) => p.id), ['linked', 'typed', 'unknown']);
    expect(
      proposals.map((p) => localizedOfferedTitle(l10n, p)),
      ['Dune', 'Emma', 'Book not specified'],
    );
    expect(proposals.first.offeredBook?.id, 'dune');
    expect(proposals.last.offeredBook, isNull);
    // An empty id in the filter would make the database refuse the request.
    expect(
      requests.map((url) => url.queryParameters['id'] ?? ''),
      everyElement(isNot(contains('null'))),
    );
  });

  test('A status of an older version does not hide the other offers', () async {
    final proposals = await ExchangeRepository(await _client(
      [
        {..._offer('odd', title: 'Emma'), 'status': 'rejected'},
        _offer('typed', title: 'Emma'),
      ],
      [],
    ))
        .fetchProposals();
    expect(proposals.map((p) => p.status),
        [ExchangeStatus.cancelled, ExchangeStatus.pending]);
  });

  for (final (screen, name) in [
    (const ExchangeProposalsScreen(showSent: true), 'list'),
    (const ExchangeProposalScreen(proposalId: 'typed'), 'details'),
    (const ExchangeProposalScreen(proposalId: 'unknown'), 'details, no title'),
  ]) {
    testWidgets('An offer without a linked book is shown: $name',
        (tester) async {
      final client = (await tester.runAsync(() => _client(offers, [])))!;
      final cubit = ExchangeCubit(ExchangeRepository(client));
      addTearDown(cubit.close);
      await tester.runAsync(cubit.load);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => AuthBloc(AuthRepository(client))),
            BlocProvider.value(value: cubit),
            BlocProvider(
              create: (_) => NotificationsBloc(
                NotificationRepository(DbHelper.instance, client),
              ),
            ),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: screen,
          ),
        ),
      );
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
      expect(tester.takeException(), isNull);
      if (name != 'list') {
        expect(
          find.text(name == 'details' ? 'Emma' : 'Book not specified'),
          findsWidgets,
        );
      }
    });
  }
}
