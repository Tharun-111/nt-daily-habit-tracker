import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nt_daily_habit_tracker/services/api_service.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Local create, idempotent completion, profile isolation and delete', () async {
    SharedPreferences.setMockInitialValues({});
    final a = await ApiService.getOrCreateUser('Sample A');
    final b = await ApiService.getOrCreateUser('Sample B');
    expect((await ApiService.getOrCreateUser('Sample A')).id, a.id);
    final h = await ApiService.createHabit(a.id, 'Read', 'Example', '#4CAF50');
    expect((await ApiService.getHabits(a.id)).length, 1);
    expect((await ApiService.getHabits(b.id)).isEmpty, true);
    await ApiService.completeHabit(h.id!);
    await ApiService.completeHabit(h.id!);
    expect((await ApiService.getCompletions(h.id!)).length, 1);
    final streak = await ApiService.getStreak(h.id!);
    expect(streak.streak, 1);
    expect(streak.longestStreak, 1);
    await ApiService.deleteHabit(h.id!);
    expect((await ApiService.getHabits(a.id)).isEmpty, true);
    expect((await ApiService.getCompletions(h.id!)).isEmpty, true);
  });
}
