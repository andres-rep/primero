import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_polla/core/network/http_client.dart';
import 'package:mocktail/mocktail.dart';

class MockDio extends Mock implements Dio {
  @override
  BaseOptions options = BaseOptions();
}

void main() {
  group('HttpRetryConfig', () {
    test('default values are correct', () {
      const config = HttpRetryConfig();
      expect(config.maxRetries, 3);
      expect(config.retryInterval, const Duration(seconds: 2));
      expect(
        config.retryableStatusCodes,
        [408, 429, 500, 502, 503, 504],
      );
    });

    test('custom values are preserved', () {
      const config = HttpRetryConfig(
        maxRetries: 5,
        retryInterval: Duration(seconds: 5),
        retryableStatusCodes: [500, 503],
      );
      expect(config.maxRetries, 5);
      expect(config.retryInterval, const Duration(seconds: 5));
      expect(config.retryableStatusCodes, [500, 503]);
    });
  });

  group('AppHttpClient', () {
    late MockDio mockDio;
    late AppHttpClient client;

    setUp(() {
      mockDio = MockDio();
      client = AppHttpClient(dio: mockDio);
    });

    test('configures 10-second timeout by default', () {
      // Create a fresh client without mock to check default options
      final freshClient = AppHttpClient();
      expect(
        freshClient.dio.options.connectTimeout,
        const Duration(seconds: 10),
      );
      expect(
        freshClient.dio.options.receiveTimeout,
        const Duration(seconds: 10),
      );
      expect(
        freshClient.dio.options.sendTimeout,
        const Duration(seconds: 10),
      );
      freshClient.close();
    });

    test('configures custom timeout', () {
      final customClient = AppHttpClient(
        timeout: const Duration(seconds: 30),
      );
      expect(
        customClient.dio.options.connectTimeout,
        const Duration(seconds: 30),
      );
      customClient.close();
    });

    test('configures base URL', () {
      final customClient = AppHttpClient(
        baseUrl: 'https://api.example.com',
      );
      expect(customClient.dio.options.baseUrl, 'https://api.example.com');
      customClient.close();
    });

    test('configures default headers', () {
      final customClient = AppHttpClient(
        defaultHeaders: {'X-Api-Key': 'test-key'},
      );
      expect(customClient.dio.options.headers['X-Api-Key'], 'test-key');
      customClient.close();
    });

    test('GET request succeeds on first attempt', () async {
      final response = Response<Map<String, dynamic>>(
        requestOptions: RequestOptions(path: '/test'),
        statusCode: 200,
        data: {'result': 'ok'},
      );

      when(() => mockDio.get<Map<String, dynamic>>(
            '/test',
            queryParameters: any(named: 'queryParameters'),
            options: any(named: 'options'),
          )).thenAnswer((_) async => response);

      final result = await client.get<Map<String, dynamic>>('/test');
      expect(result.statusCode, 200);
      expect(result.data, {'result': 'ok'});
    });

    test('GET request retries on timeout and succeeds', () async {
      var callCount = 0;

      when(() => mockDio.get<String>(
            '/test',
            queryParameters: any(named: 'queryParameters'),
            options: any(named: 'options'),
          )).thenAnswer((_) async {
        callCount++;
        if (callCount < 2) {
          throw DioException(
            type: DioExceptionType.connectionTimeout,
            requestOptions: RequestOptions(path: '/test'),
          );
        }
        return Response<String>(
          requestOptions: RequestOptions(path: '/test'),
          statusCode: 200,
          data: 'success',
        );
      });

      final result = await client.get<String>(
        '/test',
        enableRetry: true,
      );
      expect(result.data, 'success');
      expect(callCount, 2);
    });

    test('GET request throws after max retries exhausted', () async {
      when(() => mockDio.get<String>(
            '/test',
            queryParameters: any(named: 'queryParameters'),
            options: any(named: 'options'),
          )).thenThrow(DioException(
        type: DioExceptionType.connectionTimeout,
        requestOptions: RequestOptions(path: '/test'),
      ));

      expect(
        () => client.get<String>('/test', enableRetry: true),
        throwsA(isA<DioException>()),
      );
    });

    test('GET request retries on retryable status codes', () async {
      var callCount = 0;

      when(() => mockDio.get<String>(
            '/test',
            queryParameters: any(named: 'queryParameters'),
            options: any(named: 'options'),
          )).thenAnswer((_) async {
        callCount++;
        if (callCount < 2) {
          throw DioException(
            type: DioExceptionType.badResponse,
            requestOptions: RequestOptions(path: '/test'),
            response: Response(
              requestOptions: RequestOptions(path: '/test'),
              statusCode: 503,
            ),
          );
        }
        return Response<String>(
          requestOptions: RequestOptions(path: '/test'),
          statusCode: 200,
          data: 'recovered',
        );
      });

      final result = await client.get<String>('/test', enableRetry: true);
      expect(result.data, 'recovered');
      expect(callCount, 2);
    });

    test('GET request does not retry on non-retryable errors', () async {
      var callCount = 0;

      when(() => mockDio.get<String>(
            '/test',
            queryParameters: any(named: 'queryParameters'),
            options: any(named: 'options'),
          )).thenAnswer((_) async {
        callCount++;
        throw DioException(
          type: DioExceptionType.badResponse,
          requestOptions: RequestOptions(path: '/test'),
          response: Response(
            requestOptions: RequestOptions(path: '/test'),
            statusCode: 404,
          ),
        );
      });

      expect(
        () => client.get<String>('/test', enableRetry: true),
        throwsA(isA<DioException>()),
      );
      expect(callCount, 1);
    });

    test('POST request does not retry by default', () async {
      var callCount = 0;

      when(() => mockDio.post<String>(
            '/test',
            data: any(named: 'data'),
            queryParameters: any(named: 'queryParameters'),
            options: any(named: 'options'),
          )).thenAnswer((_) async {
        callCount++;
        throw DioException(
          type: DioExceptionType.connectionTimeout,
          requestOptions: RequestOptions(path: '/test'),
        );
      });

      expect(
        () => client.post<String>('/test', data: {'key': 'value'}),
        throwsA(isA<DioException>()),
      );
      expect(callCount, 1);
    });

    test('POST request retries when enableRetry is true', () async {
      var callCount = 0;

      when(() => mockDio.post<String>(
            '/test',
            data: any(named: 'data'),
            queryParameters: any(named: 'queryParameters'),
            options: any(named: 'options'),
          )).thenAnswer((_) async {
        callCount++;
        if (callCount < 2) {
          throw DioException(
            type: DioExceptionType.connectionTimeout,
            requestOptions: RequestOptions(path: '/test'),
          );
        }
        return Response<String>(
          requestOptions: RequestOptions(path: '/test'),
          statusCode: 201,
          data: 'created',
        );
      });

      final result = await client.post<String>(
        '/test',
        data: {'key': 'value'},
        enableRetry: true,
      );
      expect(result.data, 'created');
      expect(callCount, 2);
    });

    test('retries on connection error', () async {
      var callCount = 0;

      when(() => mockDio.get<String>(
            '/test',
            queryParameters: any(named: 'queryParameters'),
            options: any(named: 'options'),
          )).thenAnswer((_) async {
        callCount++;
        if (callCount < 2) {
          throw DioException(
            type: DioExceptionType.connectionError,
            requestOptions: RequestOptions(path: '/test'),
          );
        }
        return Response<String>(
          requestOptions: RequestOptions(path: '/test'),
          statusCode: 200,
          data: 'ok',
        );
      });

      final result = await client.get<String>('/test', enableRetry: true);
      expect(result.data, 'ok');
      expect(callCount, 2);
    });
  });
}
