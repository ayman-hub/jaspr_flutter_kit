import 'package:dio/dio.dart';
import 'package:web/web.dart' as web;

/// Normalized API error extracted from [DioException].
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() =>
      statusCode != null ? '[$statusCode] $message' : message;
}

/// Centralized HTTP helper powered by `package:dio` (Pure Dart, works on Web).
class DioHelper {
  static Dio? _dio;

  static Dio get instance {
    final client = _dio;
    if (client == null) {
      throw StateError('Call DioHelper.init() before making API requests.');
    }
    return client;
  }

  static void init({
    required String baseUrl,
    Duration timeout = const Duration(seconds: 15),
  }) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: timeout,
        receiveTimeout: timeout,
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = web.window.localStorage.getItem('auth_token');
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) {
          handler.next(error);
        },
      ),
    );

    _dio = dio;
  }

  static Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await instance.get<T>(path, queryParameters: queryParameters);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  static Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await instance.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  static ApiException _mapError(DioException e) {
    final status = e.response?.statusCode;
    return switch (e.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout =>
        const ApiException('انتهت مهلة الاتصال بالسيرفر'),
      DioExceptionType.connectionError =>
        const ApiException('تعذر الاتصال بالإنترنت أو بالسيرفر'),
      DioExceptionType.badResponse => ApiException(
          'خطأ من السيرفر (${status ?? 'غير معروف'})',
          statusCode: status,
        ),
      _ => ApiException(e.message ?? 'حدث خطأ غير متوقع', statusCode: status),
    };
  }
}
