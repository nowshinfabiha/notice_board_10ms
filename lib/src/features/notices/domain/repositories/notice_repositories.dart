import '../entities/notice.dart';

abstract class NoticeRepository {
  Future<List<Notice>> getNotices({bool unreadOnly = false});
  Future<void> markAsRead(String id);
  Future<void> markAllAsRead();
  Future<void> syncReadState({required String id, required bool isRead});
}
