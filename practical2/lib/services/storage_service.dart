import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

class StorageService {
  static const String key = "fair_participation_history";

  static Future<void> joinFair(String fairName, int points) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> history = prefs.getStringList(key) ?? [];

    String formattedTime =
        DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());

    final newEntry = jsonEncode({
      "fairName": fairName,
      "points": points,
      "timestamp": formattedTime,
    });

    history.add(newEntry);
    await prefs.setStringList(key, history);
  }

  static Future<List<Map<String, dynamic>>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> history = prefs.getStringList(key) ?? [];

    return history
        .map((item) => jsonDecode(item) as Map<String, dynamic>)
        .toList();
  }

  static Future<int> getTotalPoints() async {
    final history = await getHistory();
    int total = 0;
    for (var item in history) {
      total += (item['points'] as int?) ?? 0;
    }
    return total;
  }

  static Future<bool> hasCheckedIn(String fairName) async {
    final history = await getHistory();
    return history.any((item) => item['fairName'] == fairName);
  }

  // --- NEW METHOD: Delete specific check-in ---
  static Future<void> deleteCheckIn(String timestamp) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> history = prefs.getStringList(key) ?? [];

    // Remove the item where the timestamp matches
    history.removeWhere((item) {
      final decoded = jsonDecode(item) as Map<String, dynamic>;
      return decoded["timestamp"] == timestamp;
    });

    await prefs.setStringList(key, history);
  }
}