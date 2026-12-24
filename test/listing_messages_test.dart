import 'dart:convert';

import 'package:bookhive_mvp/core/database/db_helper.dart';
import 'package:bookhive_mvp/core/localization/error_localization.dart';
import 'package:bookhive_mvp/core/models/listing_model.dart';
import 'package:bookhive_mvp/core/services/media_service.dart';
import 'package:bookhive_mvp/core/widgets/snack_bar.dart';
import 'package:bookhive_mvp/features/store/data/store_repository.dart';
import 'package:bookhive_mvp/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _seller = 'a0000000-0000-0000-0000-000000000001';

/// Refuses every listing like the database does when one is already active.
Future<StoreRepository> _repository() async {
  final client = SupabaseClient(
    'http://localhost',
    'key',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
    httpClient: MockClient(
      (request) async => http.Response(
        jsonEncode({
          'code': '23505',
          'message': 'duplicate key value violates unique constraint '
              '"listings_one_active_per_type"',
          'details': null,
          'hint': null,
        }),
        409,
        headers: {'content-type': 'application/json; charset=utf-8'},
        request: request,
      ),
    ),
  );
  String part(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  final expires = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
  await client.auth.setInitialSession(jsonEncode({
    'access_token':
        '${part({'alg': 'HS256'})}.${part({'sub': _seller, 'exp': expires})}.x',
    'token_type': 'bearer',
    'expires_in': 3600,
    'refresh_token': 'refresh',
    'user': {
      'id': _seller,
      'aud': 'authenticated',
      'app_metadata': <String, dynamic>{},
      'user_metadata': <String, dynamic>{},
      'created_at': '2026-01-01T10:00:00Z',
    },
  }));
  return StoreRepository(DbHelper.instance, client, MediaService(client));
}

StoreListingModel _listing(ListingType type) => StoreListingModel(
      id: 'listing',
      bookId: 'book',
      title: 'Dune',
      author: 'Frank Herbert',
      description: '',
      genre: 'Fantasy',
      condition: 'Good',
      format: 'Paperback',
      language: 'English',
      type: type,
      sellerId: _seller,
      sellerName: 'Amel',
      sellerUsername: 'amel',
      sellerCity: '',
      sellerPhone: '',
      coverStartColor: Colors.amber,
      coverEndColor: Colors.brown,
    );

void main() {
  for (final type in ListingType.values) {
    testWidgets('A second active ${type.name} listing is explained',
        (tester) async {
      final (added, activated) = (await tester.runAsync(() async {
        final store = await _repository();
        return (
          await store.addListing(_listing(type)),
          await store.updateListing(_listing(type)),
        );
      }))!;
      expect(added.success, isFalse);
      expect(activated.success, isFalse);
      expect(activated.message, added.message);

      final shown = <String>{};
      for (final locale in AppLocalizations.supportedLocales) {
        final l10n = await AppLocalizations.delegate.load(locale);
        final expected = type == ListingType.sale
            ? l10n.errorAlreadyForSale
            : l10n.errorAlreadyForExchange;
        expect(localizedError(l10n, added.message), expected);
        shown.add(expected);

        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey(locale),
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => MySnackBar.showError(context, added.message),
                  child: const Text('save'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('save'));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text(expected), findsOneWidget);
        await tester.pump(const Duration(seconds: 10));
        await tester.pumpAndSettle();
      }
      expect(shown, hasLength(3));
    });
  }
}
