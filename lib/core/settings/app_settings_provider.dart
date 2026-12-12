import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden in main()');
});

enum LockSessionMode { perSession, fiveMinutes, immediate }

@immutable
class AppSettingsState {
  final ThemeMode themeMode;
  final Locale locale;
  final bool appLockEnabled;
  final bool biometricLockEnabled;
  final LockSessionMode lockSessionMode;
  final bool localAlarmsEnabled;
  final bool hasPromptedStartupPermissions;
  final DateTime? lastBackupAt;

  const AppSettingsState({
    this.themeMode = ThemeMode.light,
    this.locale = const Locale('fa'),
    this.appLockEnabled = false,
    this.biometricLockEnabled = true,
    this.lockSessionMode = LockSessionMode.perSession,
    this.localAlarmsEnabled = true,
    this.hasPromptedStartupPermissions = false,
    this.lastBackupAt,
  });

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    Locale? locale,
    bool? appLockEnabled,
    bool? biometricLockEnabled,
    LockSessionMode? lockSessionMode,
    bool? localAlarmsEnabled,
    bool? hasPromptedStartupPermissions,
    DateTime? lastBackupAt,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      locale: locale ?? this.locale,
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      biometricLockEnabled: biometricLockEnabled ?? this.biometricLockEnabled,
      lockSessionMode: lockSessionMode ?? this.lockSessionMode,
      localAlarmsEnabled: localAlarmsEnabled ?? this.localAlarmsEnabled,
      hasPromptedStartupPermissions:
          hasPromptedStartupPermissions ?? this.hasPromptedStartupPermissions,
      lastBackupAt: lastBackupAt ?? this.lastBackupAt,
    );
  }
}

class AppSettingsNotifier extends Notifier<AppSettingsState> {
  static const _kThemeMode = 'damchin_theme_mode';
  static const _kLocale = 'damchin_locale';
  static const _kAppLock = 'damchin_app_lock';
  static const _kBiometricLock = 'damchin_biometric_lock';
  static const _kLockSessionMode = 'damchin_lock_session_mode';
  static const _kAlarms = 'damchin_alarms_enabled';
  static const _kStartupPermissionsPrompted = 'damchin_startup_permissions_prompted';
  static const _kLastBackup = 'damchin_last_backup_iso';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  AppSettingsState build() {
    final themeIdx = _prefs.getInt(_kThemeMode) ?? ThemeMode.light.index;
    final langCode = _prefs.getString(_kLocale) ?? 'fa';
    final lock = _prefs.getBool(_kAppLock) ?? false;
    final bio = _prefs.getBool(_kBiometricLock) ?? true;
    final sessionIdx =
        _prefs.getInt(_kLockSessionMode) ?? LockSessionMode.perSession.index;
    final alarms = _prefs.getBool(_kAlarms) ?? true;
    final permsPrompted = _prefs.getBool(_kStartupPermissionsPrompted) ?? false;
    final backupIso = _prefs.getString(_kLastBackup);

    return AppSettingsState(
      themeMode: ThemeMode.values[themeIdx.clamp(0, ThemeMode.values.length - 1)],
      locale: Locale(langCode),
      appLockEnabled: lock,
      biometricLockEnabled: bio,
      lockSessionMode: LockSessionMode
          .values[sessionIdx.clamp(0, LockSessionMode.values.length - 1)],
      localAlarmsEnabled: alarms,
      hasPromptedStartupPermissions: permsPrompted,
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

  Future<void> toggleBiometricLock(bool enabled) async {
    state = state.copyWith(biometricLockEnabled: enabled);
    await _prefs.setBool(_kBiometricLock, enabled);
  }

  Future<void> setLockSessionMode(LockSessionMode mode) async {
    state = state.copyWith(lockSessionMode: mode);
    await _prefs.setInt(_kLockSessionMode, mode.index);
  }

  Future<void> toggleLocalAlarms(bool enabled) async {
    state = state.copyWith(localAlarmsEnabled: enabled);
    await _prefs.setBool(_kAlarms, enabled);
  }

  Future<void> markStartupPermissionsPrompted() async {
    if (state.hasPromptedStartupPermissions) return;
    state = state.copyWith(hasPromptedStartupPermissions: true);
    await _prefs.setBool(_kStartupPermissionsPrompted, true);
  }

  Future<void> recordBackupTimestamp(DateTime timestamp) async {
    state = state.copyWith(lastBackupAt: timestamp);
    await _prefs.setString(_kLastBackup, timestamp.toIso8601String());
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettingsState>(AppSettingsNotifier.new);
