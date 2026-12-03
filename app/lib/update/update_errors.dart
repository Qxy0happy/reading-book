class UpdateException implements Exception {
  const UpdateException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}

class DownloadCancelled implements Exception {
  const DownloadCancelled();
}
