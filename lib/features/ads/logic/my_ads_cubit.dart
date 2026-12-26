import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/bloc/async_status.dart';
import '../../../core/models/ad_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/services/media_service.dart';
import '../../../core/utils/network_errors.dart';
import '../data/ad_repository.dart';

class MyAdsState extends Equatable {
  final AsyncStatus status;
  final List<AdModel>? ads;
  final String? errorMessage;

  const MyAdsState({
    this.status = AsyncStatus.initial,
    this.ads,
    this.errorMessage,
  });

  int get liveCount =>
      ads?.where((ad) => ad.status == AdStatus.live).length ?? 0;

  bool get isFull =>
      (ads?.where((ad) => ad.usesPlace).length ?? 0) >= AdModel.maxLive;

  AdModel? findById(String id) => ads?.where((ad) => ad.id == id).firstOrNull;

  @override
  List<Object?> get props => [status, ads, errorMessage];
}

class MyAdsCubit extends Cubit<MyAdsState> {
  final AdRepository _repository;
  int _request = 0;

  MyAdsCubit(this._repository) : super(const MyAdsState());

  Future<void> load() async {
    final request = ++_request;
    emit(MyAdsState(status: AsyncStatus.loading, ads: state.ads));
    MyAdsState next;
    try {
      next = MyAdsState(
        status: AsyncStatus.success,
        ads: await _repository.fetchMyAds(),
      );
    } catch (error) {
      next = MyAdsState(
        status: AsyncStatus.failure,
        ads: state.ads,
        errorMessage: errorMessage(error),
      );
    }
    if (!isClosed && request == _request) emit(next);
  }

  void clear() {
    _request++;
    emit(const MyAdsState());
  }

  Future<ReturnResult<void>> save({
    AdModel? previous,
    required String title,
    required String body,
    required AdTarget opens,
    String? listingId,
    String? imagePath,
    PickedPhoto? photo,
  }) =>
      _thenReload(_repository.save(
        previous: previous,
        title: title,
        body: body,
        opens: opens,
        listingId: listingId,
        imagePath: imagePath,
        photo: photo,
      ));

  Future<ReturnResult<void>> setPaused(AdModel ad, {required bool isPaused}) =>
      _thenReload(_repository.setPaused(ad, isPaused: isPaused));

  Future<ReturnResult<void>> delete(AdModel ad) =>
      _thenReload(_repository.delete(ad));

  Future<ReturnResult<void>> _thenReload(
    Future<ReturnResult<void>> action,
  ) async {
    final result = await action;
    if (!isClosed) await load();
    return result;
  }
}
