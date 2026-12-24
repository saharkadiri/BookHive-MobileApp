import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/models/book_model.dart';
import '../../../core/models/exchange_proposal_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/network_errors.dart';

class ExchangeRepository {
  final SupabaseClient _supabase;

  ExchangeRepository(this._supabase);

  /// Offers received and sent by the signed-in reader, newest first.
  Future<List<ExchangeProposalModel>> fetchProposals() async {
    if (_supabase.auth.currentUser == null) return const [];
    final rows = await _supabase
        .from('exchange_proposals')
        .select()
        .order('created_at', ascending: false);
    if (rows.isEmpty) return const [];

    final listings = await _supabase
        .from('marketplace_listings')
        .select('id, book_id, condition, book_format')
        .inFilter('id', {for (final row in rows) row['listing_id']}.toList());
    final listingsById = {for (final row in listings) row['id']: row};
    final [books, readers] = await Future.wait([
      _supabase.from('books').select().inFilter(
          'id',
          {
            for (final row in listings) row['book_id'],
            for (final row in rows)
              if (row['offered_book_id'] != null) row['offered_book_id'],
          }.toList()),
      _supabase.from('public_profiles').select('id, full_name').inFilter(
          'id',
          {
            for (final row in rows) ...[
              if (row['owner_id'] != null) row['owner_id'],
              row['proposer_id'],
            ],
          }.toList()),
    ]);
    final booksById = {
      for (final row in books) row['id']: BookModel.fromRow(row),
    };
    final names = {
      for (final row in readers) row['id']: row['full_name'] as String? ?? '',
    };

    final proposals = <ExchangeProposalModel>[];
    for (final row in rows) {
      final listing = listingsById[row['listing_id']];
      final wanted = booksById[listing?['book_id']];
      final offered = booksById[row['offered_book_id']];
      if (listing == null || wanted == null) continue;
      proposals.add(
        ExchangeProposalModel(
          id: row['id'] as String,
          listingId: row['listing_id'] as String,
          ownerId: row['owner_id'] as String? ?? '',
          ownerName: names[row['owner_id']] ?? '',
          proposerId: row['proposer_id'] as String,
          proposerName: names[row['proposer_id']] ?? '',
          wantedBook: wanted,
          wantedCondition: listing['condition'] as String? ?? '',
          wantedFormat: listing['book_format'] as String? ?? '',
          offeredBook: offered,
          offeredTitle: offered?.title ??
              (row['offered_book_title'] as String? ?? '').trim(),
          offeredCondition: row['offered_condition'] as String? ?? '',
          offeredFormat: row['offered_format'] as String? ?? '',
          message: row['message'] as String? ?? '',
          handover: row['handover'] as String? ?? '',
          // An older version may have stored a status this one does not know.
          status: ExchangeStatus.values.asNameMap()[row['status']] ??
              ExchangeStatus.cancelled,
          createdAt: parseDate(row['created_at']) ?? DateTime.now(),
        ),
      );
    }
    return proposals;
  }

  Future<ReturnResult<String>> propose({
    required String listingId,
    required String offeredBookId,
    String? offeredListingId,
    required String condition,
    String format = '',
    String message = '',
    String handover = '',
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return ReturnResult.error('Sign in to propose an exchange.');
    }
    try {
      final row = await _supabase
          .from('exchange_proposals')
          .insert({
            'listing_id': listingId,
            'proposer_id': userId,
            'offered_book_id': offeredBookId,
            'offered_listing_id': offeredListingId,
            'offered_condition': condition,
            'offered_format': format,
            'message': message.trim(),
            'handover': handover.trim(),
          })
          .select('id')
          .single();
      return ReturnResult.ok(
        message: 'Proposal sent.',
        data: row['id'] as String,
      );
    } on PostgrestException catch (error) {
      return ReturnResult.error(
        error.code == '23505'
            ? 'You already have an offer waiting on this book.'
            : error.message,
      );
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
    }
  }

  Future<ReturnResult<String>> respond(String id, {required bool accept}) =>
      _call(
        'respond_to_exchange',
        {'proposal': id, 'accept': accept},
        accept ? 'Exchange accepted.' : 'Exchange declined.',
      );

  Future<ReturnResult<String>> withdraw(String id) =>
      _call('cancel_exchange', {'proposal': id}, 'Offer withdrawn.');

  /// The other reader's phone number, once the swap is accepted.
  Future<String?> contact(String id) async =>
      await _supabase.rpc<dynamic>('exchange_contact', params: {'proposal': id})
          as String?;

  Future<ReturnResult<String>> _call(
    String function,
    Map<String, dynamic> params,
    String success,
  ) async {
    try {
      await _supabase.rpc<dynamic>(function, params: params);
      return ReturnResult.ok(message: success);
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
    }
  }
}
