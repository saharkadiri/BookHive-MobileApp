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
