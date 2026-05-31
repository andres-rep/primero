import 'package:dio/dio.dart';

/// Configuration for the HTTP client retry behavior.
class HttpRetryConfig {
  const HttpRetryConfig({
    this.maxRetries = 3,
    this.retryInterval = const Duration(seconds: 2),
    this.retryableStatusCodes = const [408, 429, 500, 502, 503, 504],
  });

  /// Maximum number of retry attempts for failed requests.
  final int maxRetries;

  /// Interval between retry attempts.
  final Duration retryInterval;

  /// HTTP status codes that trigger a retry.
  final List<int> retryableStatusCodes;
}

/// A wrapper around Dio providing:
/// - 10-second request timeout
/// - Automatic retry logic (max 3 retries for live score polling)
/// - Consistent error handling
///
/// Used primarily for API-Football polling in automatic score mode.
class AppHttpClient {
  AppHttpClient({
    Dio? dio,
    this.retryConfig = const HttpRetryConfig(),
    Duration timeout = const Duration(seconds: 10),
    String? baseUrl,
    Map<String, String>? defaultHeaders,
  }) : _dio = dio ?? Dio() {
    _dio.options = BaseOptions(
      baseUrl: baseUrl ?? '',
      connectTimeout: timeout,
      receiveTimeout: timeout,
      sendTimeout: timeout,
      headers: defaultHeaders,
    );
  }

  final Dio _dio;
  final HttpRetryConfig retryConfig;

  /// The underlying Dio instance for advanced configuration.
  Dio get dio => _dio;

  /// Performs a GET request with automatic retry logic.
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    bool enableRetry = true,
  }) async {
    return _executeWithRetry(
      () => _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: options,
      ),
      enableRetry: enableRetry,
    );
  }

  /// Performs a POST request with automatic retry logic.
  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    bool enableRetry = false,
  }) async {
    return _executeWithRetry(
      () => _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      ),
      enableRetry: enableRetry,
    );
  }

  /// Performs a PUT request with automatic retry logic.
  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    bool enableRetry = false,
  }) async {
    return _executeWithRetry(
      () => _dio.put<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      ),
      enableRetry: enableRetry,
    );
  }

  /// Performs a DELETE request with automatic retry logic.
  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    bool enableRetry = false,
  }) async {
    return _executeWithRetry(
      () => _dio.delete<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      ),
      enableRetry: enableRetry,
    );
  }

  /// Executes a request with retry logic.
  ///
  /// Retries on timeout errors and retryable status codes.
  Future<Response<T>> _executeWithRetry<T>(
    Future<Response<T>> Function() request, {
    bool enableRetry = true,
  }) async {
    int attempts = 0;
    final maxAttempts = enableRetry ? retryConfig.maxRetries + 1 : 1;

    while (true) {
      attempts++;
      try {
        return await request();
      } on DioException catch (e) {
        if (attempts >= maxAttempts || !_shouldRetry(e)) {
          rethrow;
        }
        await Future.delayed(retryConfig.retryInterval);
      }
    }
  }

  /// Determines whether a failed request should be retried.
  bool _shouldRetry(DioException error) {
    // Retry on timeout errors
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.connectionError) {
      return true;
    }

    // Retry on specific HTTP status codes
    final statusCode = error.response?.statusCode;
    if (statusCode != null &&
        retryConfig.retryableStatusCodes.contains(statusCode)) {
      return true;
    }

    return false;
  }

  /// Closes the HTTP client and releases resources.
  void close() {
    _dio.close();
  }
}
