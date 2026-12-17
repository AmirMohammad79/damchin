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
  final bool autoPromptBiometricOnLock;
  final LockSessionMode lockSessionMode;
  final bool localAlarmsEnabled;
  final bool hasPromptedStartupPermissions;
  final bool hasSeenAppTour;
  final DateTime? lastBackupAt;
  final bool focusHapticEnabled;
  final bool focusKeepAwakeEnabled;

  const AppSettingsState({
    this.themeMode = ThemeMode.light,
    this.locale = const Locale('fa'),
    this.appLockEnabled = false,
    this.biometricLockEnabled = true,
    this.autoPromptBiometricOnLock = false,
    this.lockSessionMode = LockSessionMode.perSession,
    this.localAlarmsEnabled = true,
    this.hasPromptedStartupPermissions = false,
    this.hasSeenAppTour = false,
    this.lastBackupAt,
    this.focusHapticEnabled = true,
    this.focusKeepAwakeEnabled = true,
  });

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    Locale? locale,
    bool? appLockEnabled,
    bool? biometricLockEnabled,
    bool? autoPromptBiometricOnLock,
    LockSessionMode? lockSessionMode,
    bool? localAlarmsEnabled,
    bool? hasPromptedStartupPermissions,
    bool? hasSeenAppTour,
    DateTime? lastBackupAt,
    bool? focusHapticEnabled,
    bool? focusKeepAwakeEnabled,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      locale: locale ?? this.locale,
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      biometricLockEnabled: biometricLockEnabled ?? this.biometricLockEnabled,
      autoPromptBiometricOnLock:
          autoPromptBiometricOnLock ?? this.autoPromptBiometricOnLock,
      lockSessionMode: lockSessionMode ?? this.lockSessionMode,
      localAlarmsEnabled: localAlarmsEnabled ?? this.localAlarmsEnabled,
      hasPromptedStartupPermissions:
          hasPromptedStartupPermissions ?? this.hasPromptedStartupPermissions,
      hasSeenAppTour: hasSeenAppTour ?? this.hasSeenAppTour,
      lastBackupAt: lastBackupAt ?? this.lastBackupAt,
      focusHapticEnabled: focusHapticEnabled ?? this.focusHapticEnabled,
      focusKeepAwakeEnabled:
          focusKeepAwakeEnabled ?? this.focusKeepAwakeEnabled,
    );
  }
}

class AppSettingsNotifier extends Notifier<AppSettingsState> {
  static const _kThemeMode = 'damchin_theme_mode';
  static const _kLocale = 'damchin_locale';
  static const _kAppLock = 'damchin_app_lock';
  static const _kBiometricLock = 'damchin_biometric_lock';
  static const _kAutoPromptBiometric = 'damchin_auto_prompt_biometric';
  static const _kLockSessionMode = 'damchin_lock_session_mode';
  static const _kAlarms = 'damchin_alarms_enabled';
  static const _kStartupPermissionsPrompted = 'damchin_startup_permissions_prompted';
  static const _kHasSeenAppTour = 'damchin_has_seen_app_tour';
  static const _kLastBackup = 'damchin_last_backup_iso';
  static const _kFocusHaptic = 'damchin_focus_haptic_enabled';
  static const _kFocusKeepAwake = 'damchin_focus_keep_awake_enabled';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  AppSettingsState build() {
    final themeIdx = _prefs.getInt(_kThemeMode) ?? ThemeMode.light.index;
    final langCode = _prefs.getString(_kLocale) ?? 'fa';
    final lock = _prefs.getBool(_kAppLock) ?? false;
    final bio = _prefs.getBool(_kBiometricLock) ?? true;
    final autoBio = _prefs.getBool(_kAutoPromptBiometric) ?? false;
    final sessionIdx =
        _prefs.getInt(_kLockSessionMode) ?? LockSessionMode.perSession.index;
    final alarms = _prefs.getBool(_kAlarms) ?? true;
    final permsPrompted = _prefs.getBool(_kStartupPermissionsPrompted) ?? false;
    final seenTour = _prefs.getBool(_kHasSeenAppTour) ?? false;
    final backupIso = _prefs.getString(_kLastBackup);
    final focusHaptic = _prefs.getBool(_kFocusHaptic) ?? true;
    final focusKeepAwake = _prefs.getBool(_kFocusKeepAwake) ?? true;

    return AppSettingsState(
      themeMode: ThemeMode.values[themeIdx.clamp(0, ThemeMode.values.length - 1)],
      locale: Locale(langCode),
      appLockEnabled: lock,
      biometricLockEnabled: bio,
      autoPromptBiometricOnLock: autoBio,
      lockSessionMode: LockSessionMode
          .values[sessionIdx.clamp(0, LockSessionMode.values.length - 1)],
      localAlarmsEnabled: alarms,
      hasPromptedStartupPermissions: permsPrompted,
      hasSeenAppTour: seenTour,
      lastBackupAt: backupIso != null ? DateTime.tryParse(backupIso) : null,
      focusHapticEnabled: focusHaptic,
      focusKeepAwakeEnabled: focusKeepAwake,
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

  Future<void> setAutoPromptBiometricOnLock(bool enabled) async {
    state = state.copyWith(autoPromptBiometricOnLock: enabled);
    await _prefs.setBool(_kAutoPromptBiometric, enabled);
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

  Future<void> markAppTourSeen() async {
    if (state.hasSeenAppTour) return;
    state = state.copyWith(hasSeenAppTour: true);
    await _prefs.setBool(_kHasSeenAppTour, true);
  }

  Future<void> recordBackupTimestamp(DateTime timestamp) async {
    state = state.copyWith(lastBackupAt: timestamp);
    await _prefs.setString(_kLastBackup, timestamp.toIso8601String());
  }

  Future<void> setFocusHaptic(bool enabled) async {
    state = state.copyWith(focusHapticEnabled: enabled);
    await _prefs.setBool(_kFocusHaptic, enabled);
  }

  Future<void> setFocusKeepAwake(bool enabled) async {
    state = state.copyWith(focusKeepAwakeEnabled: enabled);
    await _prefs.setBool(_kFocusKeepAwake, enabled);
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettingsState>(AppSettingsNotifier.new);
