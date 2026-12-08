import 'package:fpdart/fpdart.dart';

import '../imports/core_imports.dart';

FutureEither<T> runTask<T>(
  Future<T> Function() action, {
  required String operation,
  String category = LogCategory.app,
  Map<String, Object?> context = const {},
}) async {
  final startedAt = DateTime.now();
  AppLogger.info('$operation started', category: category, context: context);

  try {
    final result = await action();
    AppLogger.success(
      '$operation succeeded',
      category: category,
      context: {
        ...context,
        'durationMs': DateTime.now().difference(startedAt).inMilliseconds,
      },
    );
    return right(result);
  } catch (error, stackTrace) {
    AppLogger.error(
      '$operation failed',
      error: error,
      stackTrace: stackTrace,
      category: category,
      context: {
        ...context,
        'durationMs': DateTime.now().difference(startedAt).inMilliseconds,
      },
    );
    return left(Failure.fromException(error, stackTrace));
  }
}
