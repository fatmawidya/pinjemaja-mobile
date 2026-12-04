class ApiException implements Exception {
  ApiException(this.message, {this.fieldErrors = const {}, this.statusCode});

  final String message;
  final Map<String, List<String>> fieldErrors;
  final int? statusCode;

  @override
  String toString() => message;
}