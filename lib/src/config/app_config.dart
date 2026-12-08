import 'package:dio/dio.dart';

import '../features/notices/data/datasources/mock_notice_adapter.dart';
import '../middleware/dio_logging_interceptor.dart';

class AppConfig {
  AppConfig._();
  static late final Dio dio;
  static late final MockNoticeAdapter mockNoticeAdapter;

  static String get baseUrl => 'https://notice101.local';

  static Future<void> init() async {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    mockNoticeAdapter = MockNoticeAdapter(delay: const Duration(seconds: 5));
    dio.httpClientAdapter = mockNoticeAdapter;

    dio.interceptors.add(DioLoggingInterceptor());
  }
}
