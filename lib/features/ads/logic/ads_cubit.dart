import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/models/ad_model.dart';
import '../../../core/models/return_result.dart';
import '../data/ad_repository.dart';

enum AdPage { home, search, store, community }

class AdsState extends Equatable {
  final List<AdModel>? ads;

  const AdsState([this.ads]);

  AdModel? adFor(AdPage page, [int index = 0]) {
    final running = (ads ?? const <AdModel>[]).where((ad) => ad.isRunning);
    final advertisers = <String>{};
    final firsts = <AdModel>[];
    final others = <AdModel>[];
    for (final ad in running) {
      (advertisers.add(ad.ownerId) ? firsts : others).add(ad);
    }
    if (firsts.isEmpty) return null;
    final start = page.index % firsts.length;
    final ordered = [
      ...firsts.skip(start),
      ...firsts.take(start),
      ...others,
    ];
    return index < ordered.length ? ordered[index] : null;
  }

  @override
  List<Object?> get props => [ads];
}

class AdsCubit extends Cubit<AdsState> {
  final AdRepository _repository;
  int _request = 0;

  AdsCubit(this._repository) : super(const AdsState());

  Future<void> load() async {
    final request = ++_request;
    List<AdModel>? ads;
    try {
      ads = await _repository.fetchAds();
    } catch (_) {
      ads = null;
    }
    if (!isClosed && request == _request) emit(AdsState(ads));
  }

  void clear() {
    _request++;
    emit(const AdsState());
  }

  Future<ReturnResult<void>> report(AdModel ad, String reason) async {
    final result = await _repository.report(ad, reason);
    if (result.success && !isClosed) {
      emit(AdsState(state.ads?.where((other) => other.id != ad.id).toList()));
    }
    return result;
  }
}
