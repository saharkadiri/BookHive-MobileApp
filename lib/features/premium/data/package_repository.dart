import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/models/package_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/network_errors.dart';

class PackageRepository {
  final SupabaseClient _supabase;

  PackageRepository(this._supabase);

  Future<List<PackagePrice>> fetchPrices() async {
    final rows =
        await _supabase.from('package_prices').select().order('months');
    return [
      for (final row in rows)
        PackagePrice(
          package: BookHivePackage.values.byName(row['package'] as String),
          months: (row['months'] as num).toInt(),
          totalDzd: (row['total_dzd'] as num).toInt(),
        ),
    ];
  }

  Future<List<PackageOrder>> fetchOrders() async {
    if (_supabase.auth.currentUser == null) return const [];
    final rows = await _supabase
        .from('package_orders')
        .select()
        .order('created_at', ascending: false);
    return rows.map(_orderFromRow).toList();
  }

  /// Registers the order. The package starts once the team has the payment.
  Future<ReturnResult<PackageOrder>> order(PackagePrice price) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error('Sign in to choose a package.');
    }
    try {
      final row = await _supabase
          .from('package_orders')
          .insert({
            'user_id': userId,
            'package': price.package.name,
            'months': price.months,
          })
          .select()
          .single();
      return ReturnResult.ok(message: 'Order sent.', data: _orderFromRow(row));
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
    }
  }

  Future<ReturnResult<PackageOrder>> cancel(PackageOrder order) async {
    try {
      final row = await _supabase
          .from('package_orders')
          .update({'status': 'cancelled'})
          .eq('id', order.id)
          .select()
          .single();
      return ReturnResult.ok(
        message: 'Order cancelled.',
        data: _orderFromRow(row),
      );
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
    }
  }

  PackageOrder _orderFromRow(Map<String, dynamic> row) => PackageOrder(
        id: row['id'] as String,
        package: BookHivePackage.values.byName(row['package'] as String),
        months: (row['months'] as num).toInt(),
        totalDzd: (row['total_dzd'] as num).toInt(),
        status: PackageOrderStatus.values.byName(row['status'] as String),
        startsAt: parseDate(row['starts_at']),
        endsAt: parseDate(row['ends_at']),
      );
}
