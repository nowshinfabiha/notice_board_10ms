import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show rootBundle;

class MockNoticeAdapter implements HttpClientAdapter {
  List<Map<String, dynamic>>? _inMemoryNotices;

  /// Debug switch: makes the next load or save fail once, then resets.
  bool failNextRequestOnce = false;

  /// Configurable delay (Brief mentions 5s for loading state test, ~500ms normal).
  Duration delay;

  MockNoticeAdapter({this.delay = const Duration(seconds: 5)});

  Future<void> _ensureInitialized(Set<String> persistedReadIds) async {
    if (_inMemoryNotices != null) return;

    final raw = await rootBundle.loadString('assets/mock/notices.json');
    final decoded = json.decode(raw) as Map<String, dynamic>;
    final list = List<Map<String, dynamic>>.from(decoded['notices'] as List);

    // Apply persisted read flags from local storage so state survives restart
    for (final item in list) {
      if (persistedReadIds.contains(item['id'])) {
        item['is_read'] = true;
      }
    }
    _inMemoryNotices = list;
  }

  /// Sync read IDs from SharedPreferences before first fetch
  Set<String> initialPersistedReadIds = {};

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await Future<void>.delayed(delay);

    // Trigger simulated failure once if debug switch is enabled
    if (failNextRequestOnce) {
      failNextRequestOnce = false;
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: options,
          statusCode: 500,
          statusMessage: 'Simulated Mock Server Error',
        ),
      );
    }

    await _ensureInitialized(initialPersistedReadIds);
    final path = options.path;
    final method = options.method.toUpperCase();

    // 1. GET /notices (and ?filter=unread)
    if (method == 'GET' && path == '/notices') {
      final filter = options.queryParameters['filter'];
      final results = filter == 'unread'
          ? _inMemoryNotices!.where((n) => n['is_read'] == false).toList()
          : List<Map<String, dynamic>>.from(_inMemoryNotices!);

      return _jsonResponse(200, {
        'server_time': DateTime.now().toIso8601String(),
        'notices': results,
      });
    }

    // 2. POST /notices/read-all
    if (method == 'POST' && path == '/notices/read-all') {
      int updatedCount = 0;
      for (final notice in _inMemoryNotices!) {
        if (notice['is_read'] == false) {
          notice['is_read'] = true;
          updatedCount++;
        }
      }
      return _jsonResponse(200, {'updated': updatedCount});
    }

    // 3. POST /notices/{id}/read
    final singleReadRegex = RegExp(r'^/notices/([^/]+)/read$');
    final match = singleReadRegex.firstMatch(path);
    if (method == 'POST' && match != null) {
      final id = match.group(1)!;
      final index = _inMemoryNotices!.indexWhere((n) => n['id'] == id);
      if (index != -1) {
        _inMemoryNotices![index]['is_read'] = true;
        return _jsonResponse(200, {'id': id, 'is_read': true});
      }
      return _jsonResponse(404, {'error': 'Notice not found'});
    }

    return _jsonResponse(404, {'error': 'Route not found: $method $path'});
  }

  ResponseBody _jsonResponse(int statusCode, Map<String, dynamic> data) {
    return ResponseBody.fromString(
      json.encode(data),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
