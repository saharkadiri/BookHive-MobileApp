import 'package:flutter_bloc/flutter_bloc.dart';

/// Adds [event] and waits for the first state whose result is a new one.
///
/// Subscribes before adding, so a fast answer is never missed.
Future<R> addAndWait<E, S, R extends Object>(
  Bloc<E, S> bloc,
  E event, {
  required R? Function(S state) resultOf,
}) {
  final before = resultOf(bloc.state);
  final next = bloc.stream
      .map(resultOf)
      .firstWhere((result) => result != null && !identical(result, before));
  bloc.add(event);
  return next.then((result) => result!);
}
