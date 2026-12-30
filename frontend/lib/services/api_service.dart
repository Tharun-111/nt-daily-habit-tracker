import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

// The public portfolio build is entirely local. A profile is a browser
// label, not an authenticated account. No network request is performed.
class ApiService {
  static const _key = 'nt_habits_portfolio_v1';
  static Future<Map<String, dynamic>> _read() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_key);
    return text == null
        ? {'users': [], 'habits': [], 'completions': [], 'nextId': 1}
        : Map<String, dynamic>.from(jsonDecode(text));
  }
  static Future<void> _write(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_key, jsonEncode(data))) {
      throw StateError('Could not save local records');
    }
  }
  static List<Map<String, dynamic>> _rows(Map<String, dynamic> data, String key) =>
      (data[key] as List).map((x) => Map<String, dynamic>.from(x)).toList();
  static int _id(Map<String, dynamic> data) {
    final id = data['nextId'] as int;
    data['nextId'] = id + 1;
    return id;
  }
  static String _date(DateTime now) =>
      '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  static int _day(String date) {
    final d = DateTime.parse(date);
    return DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
  }
  static Future<User> getOrCreateUser(String username) async {
    final name = username.trim();
    if (name.isEmpty || name.length > 60) throw ArgumentError('Use a short fictional profile name');
    final data = await _read();
    final users = _rows(data, 'users');
    for (final user in users) {
      if (user['username'] == name) return User.fromJson(user);
    }
    final user = {'id': _id(data), 'username': name, 'created_at': DateTime.now().toIso8601String()};
    users.add(user); data['users'] = users; await _write(data);
    return User.fromJson(user);
  }
  static Future<List<Habit>> getHabits(int userId) async {
    final data = await _read();
    return _rows(data, 'habits').where((h) => h['user_id'] == userId).map(Habit.fromJson).toList();
  }
  static Future<Habit> createHabit(int userId, String name, String description, String color) async {
    final data = await _read();
    if (!_rows(data, 'users').any((u) => u['id'] == userId)) throw StateError('Profile does not exist');
    if (name.trim().isEmpty || name.length > 100) throw ArgumentError('Provide a habit name');
    final row = {'id': _id(data), 'user_id': userId, 'name': name.trim(), 'description': description, 'color': color, 'created_at': DateTime.now().toIso8601String()};
    data['habits'] = [..._rows(data,'habits'), row]; await _write(data);
    return Habit.fromJson(row);
  }
  static Future<void> deleteHabit(int habitId) async {
    final data = await _read();
    data['habits'] = _rows(data, 'habits').where((h) => h['id'] != habitId).toList();
    data['completions'] = _rows(data, 'completions').where((c) => c['habit_id'] != habitId).toList();
    await _write(data);
  }
  static Future<void> completeHabit(int habitId) async {
    final data = await _read();
    if (!_rows(data, 'habits').any((h) => h['id'] == habitId)) throw StateError('Habit does not exist');
    final completions = _rows(data,'completions'), now = DateTime.now(), day = _date(now);
    if (completions.any((c) => c['habit_id'] == habitId && c['completed_date'] == day)) return;
    completions.add({'id':_id(data), 'habit_id':habitId, 'completed_date':day, 'completed_at':now.toIso8601String()});
    data['completions'] = completions; await _write(data);
  }
  static Future<List<Completion>> getCompletions(int habitId) async {
    final data = await _read();
    return _rows(data,'completions').where((c)=>c['habit_id']==habitId).map(Completion.fromJson).toList();
  }
  static Future<Streak> getStreak(int habitId) async {
    final all = (await getCompletions(habitId)).map((c)=>_day(c.completedDate)).toSet().toList()..sort();
    if (all.isEmpty) return Streak(streak:0,longestStreak:0);
    var best=1, run=1;
    for(var i=1;i<all.length;i++){run=all[i]==all[i-1]+1?run+1:1;if(run>best)best=run;}
    final today=_day(_date(DateTime.now()));
    return Streak(streak:(all.last==today||all.last==today-1)?run:0,longestStreak:best);
  }
}
