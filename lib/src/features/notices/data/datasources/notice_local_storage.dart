import 'package:shared_preferences/shared_preferences.dart';

class NoticeLocalStorage {
  static const _readIdsKey = 'notice_101_read_ids';
  static const _unreadIdsKey = 'notice_101_unread_ids';

  Future<Set<String>> getReadIds() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_readIdsKey) ?? <String>[];
    return list.toSet();
  }

  Future<Set<String>> getExplicitUnreadIds() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_unreadIdsKey) ?? <String>[];
    return list.toSet();
  }

  Future<void> saveReadStatus(String id, {required bool isRead}) async {
    final prefs = await SharedPreferences.getInstance();
    final readIds = (prefs.getStringList(_readIdsKey) ?? <String>[]).toSet();
    final unreadIds =
        (prefs.getStringList(_unreadIdsKey) ?? <String>[]).toSet();

    if (isRead) {
      readIds.add(id);
      unreadIds.remove(id);
    } else {
      readIds.remove(id);
      unreadIds.add(id);
    }

    await prefs.setStringList(_readIdsKey, readIds.toList());
    await prefs.setStringList(_unreadIdsKey, unreadIds.toList());
  }

  Future<void> markAllAsRead(List<String> allIds) async {
    final prefs = await SharedPreferences.getInstance();
    final readIds = (prefs.getStringList(_readIdsKey) ?? <String>[]).toSet()
      ..addAll(allIds);
    await prefs.setStringList(_readIdsKey, readIds.toList());
    await prefs.setStringList(_unreadIdsKey, <String>[]);
  }
}
