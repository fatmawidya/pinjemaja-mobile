import 'api_exception.dart';

class ApiGuard {
  static Future<T> run<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('Tidak dapat terhubung ke server...');
    }
  }
}