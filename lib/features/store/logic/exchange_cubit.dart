import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/bloc/async_status.dart';
import '../../../core/models/exchange_proposal_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/utils/network_errors.dart';
import '../data/exchange_repository.dart';

class ExchangeState extends Equatable {
  final AsyncStatus status;
  final List<ExchangeProposalModel> proposals;
  final String? errorMessage;

  const ExchangeState({
    this.status = AsyncStatus.initial,
    this.proposals = const [],
    this.errorMessage,
  });

  List<ExchangeProposalModel> received(String userId) =>
      proposals.where((p) => p.ownerId == userId).toList();

  List<ExchangeProposalModel> sent(String userId) =>
      proposals.where((p) => p.proposerId == userId).toList();

  List<ExchangeProposalModel> get active =>
      proposals.where((p) => p.isPending).toList();

  ExchangeProposalModel? findById(String id) {
    for (final proposal in proposals) {
      if (proposal.id == id) return proposal;
    }
    return null;
  }

  @override
  List<Object?> get props => [status, proposals, errorMessage];
}

class ExchangeCubit extends Cubit<ExchangeState> {
  final ExchangeRepository _repository;

  ExchangeCubit(this._repository) : super(const ExchangeState());

  Future<void> load({bool reset = false}) async {
    emit(ExchangeState(
      status: AsyncStatus.loading,
      proposals: reset ? const [] : state.proposals,
    ));
    try {
      final proposals = await _repository.fetchProposals();
      if (isClosed) return;
      emit(ExchangeState(status: AsyncStatus.success, proposals: proposals));
    } catch (error) {
      if (isClosed) return;
      emit(ExchangeState(
        status: AsyncStatus.failure,
        proposals: state.proposals,
        errorMessage: errorMessage(error),
      ));
    }
  }

  Future<ReturnResult<String>> propose({
    required String listingId,
    required String offeredBookId,
    String? offeredListingId,
    required String condition,
    String format = '',
    String message = '',
    String handover = '',
  }) =>
      _reloadAfter(_repository.propose(
        listingId: listingId,
        offeredBookId: offeredBookId,
        offeredListingId: offeredListingId,
        condition: condition,
        format: format,
        message: message,
        handover: handover,
      ));

  Future<ReturnResult<String>> respond(String id, {required bool accept}) =>
      _reloadAfter(_repository.respond(id, accept: accept));

  Future<ReturnResult<String>> withdraw(String id) =>
      _reloadAfter(_repository.withdraw(id));

  Future<String?> contact(String id) => _repository.contact(id);

  // Also after a refusal: it usually means the list on screen is outdated.
  Future<ReturnResult<String>> _reloadAfter(
    Future<ReturnResult<String>> action,
  ) async {
    final result = await action;
    await load();
    return result;
  }
}
