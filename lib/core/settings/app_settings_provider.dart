import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden in main()');
});

@immutable
class AppSettingsState {
  final ThemeMode themeMode;
  final Locale locale;
  final bool appLockEnabled;
  final bool localAlarmsEnabled;
  final DateTime? lastBackupAt;

  const AppSettingsState({
    this.themeMode = ThemeMode.light,
    this.locale = const Locale('fa'),
    this.appLockEnabled = false,
    this.localAlarmsEnabled = true,
    this.lastBackupAt,
  });

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    Locale? locale,
    bool? appLockEnabled,
    bool? localAlarmsEnabled,
    DateTime? lastBackupAt,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      locale: locale ?? this.locale,
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      localAlarmsEnabled: localAlarmsEnabled ?? this.localAlarmsEnabled,
      lastBackupAt: lastBackupAt ?? this.lastBackupAt,
    );
  }
}

class AppSettingsNotifier extends Notifier<AppSettingsState> {
  static const _kThemeMode = 'damchin_theme_mode';
  static const _kLocale = 'damchin_locale';
  static const _kAppLock = 'damchin_app_lock';
  static const _kAlarms = 'damchin_alarms_enabled';
  static const _kLastBackup = 'damchin_last_backup_iso';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  AppSettingsState build() {
    final themeIdx = _prefs.getInt(_kThemeMode) ?? ThemeMode.light.index;
    final langCode = _prefs.getString(_kLocale) ?? 'fa';
    final lock = _prefs.getBool(_kAppLock) ?? false;
    final alarms = _prefs.getBool(_kAlarms) ?? true;
    final backupIso = _prefs.getString(_kLastBackup);

    return AppSettingsState(
      themeMode: ThemeMode.values[themeIdx.clamp(0, ThemeMode.values.length - 1)],
      locale: Locale(langCode),
      appLockEnabled: lock,
      localAlarmsEnabled: alarms,
      lastBackupAt: backupIso != null ? DateTime.tryParse(backupIso) : null,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _prefs.setInt(_kThemeMode, mode.index);
  }

  Future<void> setLocale(Locale locale) async {
    state = state.copyWith(locale: locale);
    await _prefs.setString(_kLocale, locale.languageCode);
  }

  Future<void> toggleAppLock(bool enabled) async {
    state = state.copyWith(appLockEnabled: enabled);
    await _prefs.setBool(_kAppLock, enabled);
  }

  Future<void> toggleLocalAlarms(bool enabled) async {
    state = state.copyWith(localAlarmsEnabled: enabled);
    await _prefs.setBool(_kAlarms, enabled);
  }

  Future<void> recordBackupTimestamp(DateTime timestamp) async {
    state = state.copyWith(lastBackupAt: timestamp);
    await _prefs.setString(_kLastBackup, timestamp.toIso8601String());
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettingsState>(AppSettingsNotifier.new);
