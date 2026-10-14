sealed class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

class StaleDataException extends AppException {
  const StaleDataException([
    super.message = 'This item was modified by someone else. Please try again.',
  ]);
}

class TaskNotFoundException extends AppException {
  const TaskNotFoundException([super.message = 'This task no longer exists.']);
}

class PermissionDeniedException extends AppException {
  const PermissionDeniedException([
    super.message = 'You do not have permission to do this.',
  ]);
}

class NetworkException extends AppException {
  const NetworkException([
    super.message = 'No internet connection. Please try again.',
  ]);
}

class ValidationException extends AppException {
  const ValidationException(super.message);
}

class GenericAppException extends AppException {
  const GenericAppException(super.message);
}
