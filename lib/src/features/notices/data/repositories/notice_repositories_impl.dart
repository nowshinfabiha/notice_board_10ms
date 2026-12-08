import 'package:dio/dio.dart';
import 'package:flutter_codebase/src/features/notices/domain/repositories/notice_repositories.dart';

import '../../domain/entities/notice.dart';
import '../datasources/mock_notice_adapter.dart';
import '../datasources/notice_local_storage.dart';
import '../models/notice_dto.dart';

class NoticeRepositoryImpl implements NoticeRepository {
  NoticeRepositoryImpl({
    required Dio dio,
    required MockNoticeAdapter mockAdapter,
    required NoticeLocalStorage localStorage,
  })  : _dio = dio,
        _mockAdapter = mockAdapter,
        _localStorage = localStorage;

  final Dio _dio;
  final MockNoticeAdapter _mockAdapter;
  final NoticeLocalStorage _localStorage;

  @override
  Future<List<Notice>> getNotices({bool unreadOnly = false}) async {
    // Sync local storage read IDs into Mock API before fetching
    final persistedReadIds = await _localStorage.getReadIds();
    final explicitUnreadIds = await _localStorage.getExplicitUnreadIds();
    _mockAdapter.initialPersistedReadIds = persistedReadIds;

    final response = await _dio.get<Map<String, dynamic>>(
      '/notices',
      queryParameters: unreadOnly ? {'filter': 'unread'} : null,
    );

    final data = response.data;
    if (data == null || data['notices'] == null) {
      return [];
    }

    final rawList = List<Map<String, dynamic>>.from(data['notices'] as List);
    final notices = rawList.map((json) {
      final dto = NoticeDto.fromJson(json);
      final entity = dto.toEntity();
      if (explicitUnreadIds.contains(entity.id)) {
        return entity.copyWith(isRead: false);
      }
      if (persistedReadIds.contains(entity.id)) {
        return entity.copyWith(isRead: true);
      }
      return entity;
    }).toList();

    if (unreadOnly) {
      return notices.where((n) => !n.isRead).toList();
    }
    return notices;
  }

  @override
  Future<void> markAsRead(String id) async {
    await _dio.post<Map<String, dynamic>>('/notices/$id/read');
    await _localStorage.saveReadStatus(id, isRead: true);
  }

  @override
  Future<void> markAllAsRead() async {
    final response =
        await _dio.post<Map<String, dynamic>>('/notices/read-all');
    if (response.statusCode == 200) {
      final allNotices = await getNotices();
      await _localStorage.markAllAsRead(allNotices.map((e) => e.id).toList());
    }
  }

  @override
  Future<void> syncReadState({required String id, required bool isRead}) async {
    await _localStorage.saveReadStatus(id, isRead: isRead);
  }
}
