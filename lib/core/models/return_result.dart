/// The outcome of an action. Not const on purpose: each result is a new object,
/// so the same message twice in a row still counts as a new outcome.
class ReturnResult<T> {
  final bool success;
  final String message;
  final T? data;

  ReturnResult({
    required this.success,
    required this.message,
    this.data,
  });

  ReturnResult.ok({
    this.message = 'Operation completed successfully.',
    this.data,
  }) : success = true;

  ReturnResult.error(
    this.message, {
    this.data,
  }) : success = false;
}
