import 'package:shared_preferences/shared_preferences.dart';

class PreferencesRepository {
  static const String _keyIsOnboarded = 'is_onboarded';
  static const String _keyIsDarkMode = 'is_dark_mode';
  static const String _keyIsNeobrutalismTheme = 'is_neobrutalism_theme';
  static const String _keyUserName = 'user_name';
  static const String _keyUserAvatarIndex = 'user_avatar_index';
  static const String _keyGoogleAccountEmail = 'google_account_email';
  static const String _keyGoogleSheetId = 'google_sheet_id';
  static const String _keyLastSyncTimestamp = 'last_sync_timestamp';
  static const String _keyReminderTimeHour = 'reminder_time_hour';
  static const String _keyReminderTimeMinute = 'reminder_time_minute';
  static const String _keySyncFrequencyMinutes = 'sync_frequency_minutes';
  static const String _keyTotalXp = 'total_xp';
  static const String _keyCurrentLevel = 'current_level';
  static const String _keyCurrentStreak = 'current_streak';
  static const String _keyLongestStreak = 'longest_streak';
  static const String _keyPerfectDays = 'perfect_days';
  static const String _keyTotalHabitsCompleted = 'total_habits_completed';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<bool> getIsOnboarded() async {
    final prefs = await _prefs;
    return prefs.getBool(_keyIsOnboarded) ?? false;
  }

  Future<void> setIsOnboarded(bool value) async {
    final prefs = await _prefs;
    await prefs.setBool(_keyIsOnboarded, value);
  }

  Future<bool> getIsDarkMode() async {
    final prefs = await _prefs;
    return prefs.getBool(_keyIsDarkMode) ?? false;
  }

  Future<void> setIsDarkMode(bool value) async {
    final prefs = await _prefs;
    await prefs.setBool(_keyIsDarkMode, value);
  }

  Future<bool> getIsNeobrutalismTheme() async {
    final prefs = await _prefs;
    return prefs.getBool(_keyIsNeobrutalismTheme) ?? false;
  }

  Future<void> setIsNeobrutalismTheme(bool value) async {
    final prefs = await _prefs;
    await prefs.setBool(_keyIsNeobrutalismTheme, value);
  }

  Future<String> getUserName() async {
    final prefs = await _prefs;
    return prefs.getString(_keyUserName) ?? '';
  }

  Future<void> setUserName(String value) async {
    final prefs = await _prefs;
    await prefs.setString(_keyUserName, value);
  }

  Future<int> getUserAvatarIndex() async {
    final prefs = await _prefs;
    return prefs.getInt(_keyUserAvatarIndex) ?? 0;
  }

  Future<void> setUserAvatarIndex(int value) async {
    final prefs = await _prefs;
    await prefs.setInt(_keyUserAvatarIndex, value);
  }

  Future<String> getGoogleAccountEmail() async {
    final prefs = await _prefs;
    return prefs.getString(_keyGoogleAccountEmail) ?? '';
  }

  Future<void> setGoogleAccountEmail(String value) async {
    final prefs = await _prefs;
    await prefs.setString(_keyGoogleAccountEmail, value);
  }

  Future<String> getGoogleSheetId() async {
    final prefs = await _prefs;
    return prefs.getString(_keyGoogleSheetId) ?? '';
  }

  Future<void> setGoogleSheetId(String value) async {
    final prefs = await _prefs;
    await prefs.setString(_keyGoogleSheetId, value);
  }

  Future<int> getLastSyncTimestamp() async {
    final prefs = await _prefs;
    return prefs.getInt(_keyLastSyncTimestamp) ?? 0;
  }

  Future<void> setLastSyncTimestamp(int value) async {
    final prefs = await _prefs;
    await prefs.setInt(_keyLastSyncTimestamp, value);
  }

  Future<int> getReminderTimeHour() async {
    final prefs = await _prefs;
    return prefs.getInt(_keyReminderTimeHour) ?? 8;
  }

  Future<void> setReminderTimeHour(int value) async {
    final prefs = await _prefs;
    await prefs.setInt(_keyReminderTimeHour, value);
  }

  Future<int> getReminderTimeMinute() async {
    final prefs = await _prefs;
    return prefs.getInt(_keyReminderTimeMinute) ?? 0;
  }

  Future<void> setReminderTimeMinute(int value) async {
    final prefs = await _prefs;
    await prefs.setInt(_keyReminderTimeMinute, value);
  }

  Future<int> getSyncFrequencyMinutes() async {
    final prefs = await _prefs;
    return prefs.getInt(_keySyncFrequencyMinutes) ?? 15;
  }

  Future<void> setSyncFrequencyMinutes(int value) async {
    final prefs = await _prefs;
    await prefs.setInt(_keySyncFrequencyMinutes, value);
  }

  Future<int> getTotalXp() async {
    final prefs = await _prefs;
    return prefs.getInt(_keyTotalXp) ?? 0;
  }

  Future<void> setTotalXp(int value) async {
    final prefs = await _prefs;
    await prefs.setInt(_keyTotalXp, value);
  }

  Future<int> getCurrentLevel() async {
    final prefs = await _prefs;
    return prefs.getInt(_keyCurrentLevel) ?? 1;
  }

  Future<void> setCurrentLevel(int value) async {
    final prefs = await _prefs;
    await prefs.setInt(_keyCurrentLevel, value);
  }

  Future<int> getCurrentStreak() async {
    final prefs = await _prefs;
    return prefs.getInt(_keyCurrentStreak) ?? 0;
  }

  Future<void> setCurrentStreak(int value) async {
    final prefs = await _prefs;
    await prefs.setInt(_keyCurrentStreak, value);
  }

  Future<int> getLongestStreak() async {
    final prefs = await _prefs;
    return prefs.getInt(_keyLongestStreak) ?? 0;
  }

  Future<void> setLongestStreak(int value) async {
    final prefs = await _prefs;
    await prefs.setInt(_keyLongestStreak, value);
  }

  Future<int> getPerfectDays() async {
    final prefs = await _prefs;
    return prefs.getInt(_keyPerfectDays) ?? 0;
  }

  Future<void> setPerfectDays(int value) async {
    final prefs = await _prefs;
    await prefs.setInt(_keyPerfectDays, value);
  }

  Future<int> getTotalHabitsCompleted() async {
    final prefs = await _prefs;
    return prefs.getInt(_keyTotalHabitsCompleted) ?? 0;
  }

  Future<void> setTotalHabitsCompleted(int value) async {
    final prefs = await _prefs;
    await prefs.setInt(_keyTotalHabitsCompleted, value);
  }

  Future<void> clearAll() async {
    final prefs = await _prefs;
    await prefs.clear();
  }
}