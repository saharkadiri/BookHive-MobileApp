/// Standardized result wrapper returned by repositories and Cubit/BLoC actions.
class ReturnResult<T> {
  final bool success;
  final String message;
  final T? data;

  const ReturnResult({
    required this.success,
    required this.message,
    this.data,
  });

  const ReturnResult.ok({
    this.message = 'Operation completed successfully.',
    this.data,
  }) : success = true;

  const ReturnResult.error(
    this.message, {
    this.data,
  }) : success = false;
}
