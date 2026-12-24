import 'package:equatable/equatable.dart';

enum BookHivePackage { basic, plus, advertising }

/// A duration a package can be bought for.
class PackagePrice extends Equatable {
  final BookHivePackage package;
  final int months;
  final int totalDzd;

  const PackagePrice({
    required this.package,
    required this.months,
    required this.totalDzd,
  });

  int get monthlyDzd => (totalDzd / months).round();

  /// Saving against paying [monthlyPrice] every month, in percent.
  int discountAgainst(int monthlyPrice) => monthlyPrice <= 0
      ? 0
      : (100 - totalDzd * 100 / (monthlyPrice * months)).round();

  @override
  List<Object?> get props => [package, months, totalDzd];
}

enum PackageOrderStatus { pending, active, cancelled }

class PackageOrder extends Equatable {
  final String id;
  final BookHivePackage package;
  final int months;
  final int totalDzd;
  final PackageOrderStatus status;
  final DateTime? startsAt;
  final DateTime? endsAt;

  const PackageOrder({
    required this.id,
    required this.package,
    required this.months,
    required this.totalDzd,
    required this.status,
    this.startsAt,
    this.endsAt,
  });

  bool isRunning([DateTime? now]) {
    final at = now ?? DateTime.now();
    return status == PackageOrderStatus.active &&
        startsAt != null &&
        endsAt != null &&
        !at.isBefore(startsAt!) &&
        at.isBefore(endsAt!);
  }

  @override
  List<Object?> get props =>
      [id, package, months, totalDzd, status, startsAt, endsAt];
}
