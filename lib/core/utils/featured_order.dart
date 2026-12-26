import '../models/book_model.dart';
import '../models/listing_model.dart';

List<StoreListingModel> featuredFirst(
  Iterable<StoreListingModel> listings, {
  DateTime? today,
}) {
  final bySeller = <String, List<StoreListingModel>>{};
  for (final listing in listings.where((l) => l.isBoosted)) {
    bySeller.putIfAbsent(listing.sellerId, () => []).add(listing);
  }
  final others = listings.where((l) => !l.isBoosted);
  if (bySeller.isEmpty) return others.toList();

  final date = today ?? DateTime.now();
  final day =
      DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
          Duration.millisecondsPerDay;
  final sellers = bySeller.keys.toList()..sort();
  final start = day % sellers.length;
  final inTurn = [...sellers.skip(start), ...sellers.take(start)];

  final featured = <StoreListingModel>[];
  for (var turn = 0; inTurn.any((s) => turn < bySeller[s]!.length); turn++) {
    for (final seller in inTurn) {
      final own = bySeller[seller]!;
      if (turn < own.length) featured.add(own[turn]);
    }
  }
  return [...featured, ...others];
}

List<BookModel> featuredBooksFirst(
  List<BookModel> books,
  Iterable<StoreListingModel> listings, {
  int? max,
  DateTime? today,
}) {
  final byId = {for (final book in books) book.id: book};
  final sold = listings.where((l) =>
      l.isBoosted &&
      l.isForSale &&
      l.status == ListingStatus.available &&
      byId.containsKey(l.bookId));
  final ids = {
    for (final listing in featuredFirst(sold, today: today)) listing.bookId,
  };
  final top = (max == null ? ids : ids.take(max)).toSet();
  if (top.isEmpty) return books;
  return [
    for (final id in top) byId[id]!,
    ...books.where((book) => !top.contains(book.id)),
  ];
}
