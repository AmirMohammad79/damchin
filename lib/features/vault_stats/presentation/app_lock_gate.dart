import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/damchin_formatters.dart';
import '../../../core/providers/damchin_providers.dart';
import '../../../core/settings/app_settings_provider.dart';
import '../../../core/theme/damchin_theme.dart';
import '../../../core/theme/damchin_tokens.dart';
import '../../../core/widgets/damchin_asset_icon.dart';
import '../../../core/widgets/damchin_surfaces.dart';

class DamchinAppLockGate extends ConsumerStatefulWidget {
  final Widget child;
  final DateTime Function()? nowProvider;

  const DamchinAppLockGate({
    super.key,
    required this.child,
    this.nowProvider,
  });

  @override
  ConsumerState<DamchinAppLockGate> createState() => _DamchinAppLockGateState();
}

enum _LockInputMode { pin, biometric }

class _DamchinAppLockGateState extends ConsumerState<DamchinAppLockGate>
    with WidgetsBindingObserver {
  bool _isLocked = false;
  bool _sessionUnlocked = false;
  bool _hasPinFallback = false;
  bool _canUseBiometrics = false;
  bool _isBiometricInFlight = false;
  bool _hasPromptedBiometricForCurrentLock = false;
  _LockInputMode _selectedMode = _LockInputMode.pin;
  DateTime? _backgroundedAt;
  String _pinError = '';
  final TextEditingController _pinController = TextEditingController();

  DateTime _now() => (widget.nowProvider ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.listenManual<bool>(
      appSettingsProvider.select((s) => s.appLockEnabled),
      (previous, next) {
        if (next && previous != true) {
          // User just turned App Lock ON inside Settings -> keep current session unlocked.
          _sessionUnlocked = true;
          _isLocked = false;
          _backgroundedAt = null;
          _hasPromptedBiometricForCurrentLock = false;
        } else if (!next) {
          _backgroundedAt = null;
          _sessionUnlocked = false;
          _hasPromptedBiometricForCurrentLock = false;
          if (_isLocked && mounted) {
            setState(() => _isLocked = false);
          }
        }
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _evaluateLock());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pinController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final settings = ref.read(appSettingsProvider);
    if (!settings.appLockEnabled) {
      _backgroundedAt = null;
      return;
    }
    if (_isBiometricInFlight) return;

    if (state == AppLifecycleState.paused) {
      _backgroundedAt = _now();
      if (settings.lockSessionMode == LockSessionMode.immediate && !_isLocked) {
        setState(() {
          _isLocked = true;
          _sessionUnlocked = false;
          _hasPromptedBiometricForCurrentLock = false;
          _pinError = '';
        });
      }
    } else if (state == AppLifecycleState.resumed) {
      final bgAt = _backgroundedAt;
      _backgroundedAt = null;

      if (!_isLocked) {
        if (settings.lockSessionMode == LockSessionMode.fiveMinutes &&
            bgAt != null &&
            _now().difference(bgAt) >= const Duration(minutes: 5)) {
          _hasPromptedBiometricForCurrentLock = false;
          _lockAndPrompt();
        } else if (settings.lockSessionMode == LockSessionMode.perSession &&
            !_sessionUnlocked) {
          _hasPromptedBiometricForCurrentLock = false;
          _lockAndPrompt();
        }
        return;
      }

      if (!_hasPromptedBiometricForCurrentLock) {
        _lockAndPrompt();
      }
    }
  }

  Future<void> _evaluateLock() async {
    final settings = ref.read(appSettingsProvider);
    if (!settings.appLockEnabled || _sessionUnlocked) return;
    _hasPromptedBiometricForCurrentLock = false;
    await _lockAndPrompt();
  }

  Future<void> _lockAndPrompt() async {
    final auth = ref.read(biometricAuthServiceProvider);
    final settings = ref.read(appSettingsProvider);
    final hasPin = await auth.hasLocalPin();
    final canBio = await auth.canCheckBiometrics();
    if (!mounted) return;

    if (!hasPin && (!settings.biometricLockEnabled || !canBio)) {
      // Avoid stranding user if no unlock method is configured on device.
      setState(() {
        _isLocked = false;
        _sessionUnlocked = true;
        _hasPromptedBiometricForCurrentLock = false;
      });
      return;
    }

    setState(() {
      _isLocked = true;
      _sessionUnlocked = false;
      _hasPinFallback = hasPin;
      _canUseBiometrics = canBio;
      _selectedMode = (!hasPin && settings.biometricLockEnabled && canBio)
          ? _LockInputMode.biometric
          : _LockInputMode.pin;
      _pinError = '';
    });

    if (settings.biometricLockEnabled &&
        settings.autoPromptBiometricOnLock &&
        canBio &&
        !_hasPromptedBiometricForCurrentLock) {
      _hasPromptedBiometricForCurrentLock = true;
      await _attemptBiometricUnlock();
    }
  }

  Future<void> _attemptBiometricUnlock() async {
    if (_isBiometricInFlight || !_isLocked) return;
    final auth = ref.read(biometricAuthServiceProvider);
    final settings = ref.read(appSettingsProvider);
    if (!settings.biometricLockEnabled) return;

    final isFa = settings.locale.languageCode == 'fa';
    _isBiometricInFlight = true;
    try {
      if (!await auth.canCheckBiometrics()) return;
      final ok = await auth.authenticateBiometric(
        localizedReason: isFa
            ? 'برای ورود به دم‌چین هویت خود را تایید کنید'
            : 'Authenticate to unlock Damchin',
      );
      if (ok && mounted) {
        _pinController.clear();
        setState(() {
          _isLocked = false;
          _sessionUnlocked = true;
          _hasPromptedBiometricForCurrentLock = false;
          _backgroundedAt = null;
          _pinError = '';
        });
      }
    } finally {
      _isBiometricInFlight = false;
    }
  }

  Future<void> _verifyPin() async {
    final isFa = ref.read(appSettingsProvider).locale.languageCode == 'fa';
    final pin = DamchinFormatters.normalizeAsciiDigits(_pinController.text.trim());
    if (pin.length < 4) return;
    final ok = await ref.read(biometricAuthServiceProvider).verifyLocalPin(pin);
    if (!mounted) return;
    if (ok) {
      _pinController.clear();
      setState(() {
        _isLocked = false;
        _sessionUnlocked = true;
        _hasPromptedBiometricForCurrentLock = false;
        _backgroundedAt = null;
        _pinError = '';
      });
    } else {
      setState(() {
        _pinError = isFa ? 'پین واردشده نادرست است' : 'Incorrect PIN';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lockEnabled = ref.watch(appSettingsProvider.select((s) => s.appLockEnabled));
    final bioEnabled = ref.watch(appSettingsProvider.select((s) => s.biometricLockEnabled));
    final isFa = ref.watch(appSettingsProvider.select((s) => s.locale.languageCode == 'fa'));

    if (!lockEnabled || !_isLocked) return widget.child;

    final bothMethodsAvailable =
        _hasPinFallback && bioEnabled && _canUseBiometrics;
    final showPinPanel =
        _hasPinFallback && (!bothMethodsAvailable || _selectedMode == _LockInputMode.pin);

    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: Material(
            color: DamchinColors.midnightDeep,
            child: Container(
              decoration: const BoxDecoration(gradient: DamchinColors.darkAmbientTopGradient),
              child: SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        24,
                        24,
                        24,
                        24 + MediaQuery.viewInsetsOf(context).bottom,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight - 48,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const DamchinAppLogo(size: 68),
                        PositionedDirectional(
                          bottom: -4,
                          end: -6,
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: DamchinColors.midnightNavy,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: DamchinColors.violetBloom.withValues(alpha: 0.7),
                                width: 1.3,
                              ),
                            ),
                            child: const Icon(
                              Icons.lock_rounded,
                              size: 14,
                              color: DamchinColors.violetBloom,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      isFa ? 'دم‌چین قفل است' : 'Damchin is Locked',
                      style: context.textTheme.headlineMedium?.copyWith(color: DamchinColors.pureWhite),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      bothMethodsAvailable
                          ? (isFa
                              ? 'روش ورود خود را انتخاب کنید (پین یا اثر انگشت)'
                              : 'Choose your unlock method (PIN or Biometrics)')
                          : (isFa
                              ? 'برای ادامه هویت خود را تایید کنید'
                              : 'Authenticate to continue'),
                      textAlign: TextAlign.center,
                      style: context.textTheme.bodySmall?.copyWith(color: DamchinColors.lavenderMuted),
                    ),
                    const SizedBox(height: 22),
                    if (bothMethodsAvailable) ...[
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 300),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: DamchinColors.midnightNavy.withValues(alpha: 0.75),
                            borderRadius: BorderRadius.circular(DamchinRadius.full),
                            border: Border.all(color: DamchinColors.darkOutlineVariant),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _LockMethodTab(
                                  key: const ValueKey('lock_method_pin_tab'),
                                  icon: Icons.dialpad_rounded,
                                  label: isFa ? 'پین انتخابی' : 'PIN Code',
                                  isSelected: _selectedMode == _LockInputMode.pin,
                                  onTap: () => setState(() {
                                    _selectedMode = _LockInputMode.pin;
                                  }),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: _LockMethodTab(
                                  key: const ValueKey('lock_method_bio_tab'),
                                  icon: Icons.fingerprint_rounded,
                                  label: isFa ? 'اثر انگشت' : 'Biometrics',
                                  isSelected: _selectedMode == _LockInputMode.biometric,
                                  onTap: () {
                                    setState(() {
                                      _selectedMode = _LockInputMode.biometric;
                                      _pinError = '';
                                    });
                                    _attemptBiometricUnlock();
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                    if (showPinPanel) ...[
                      SizedBox(
                        width: 220,
                        child: RecessedContainer(
                          isDarkSurface: true,
                          borderRadius: DamchinRadius.lg,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          child: TextField(
                            controller: _pinController,
                            keyboardType: TextInputType.number,
                            maxLength: 4,
                            obscureText: true,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.center,
                            style: context.textTheme.headlineMedium?.copyWith(
                              color: DamchinColors.pureWhite,
                              letterSpacing: 12,
                            ),
                            decoration: const InputDecoration(
                              counterText: '',
                              border: InputBorder.none,
                              hintText: '••••',
                              hintStyle: TextStyle(color: DamchinColors.lavenderMuted),
                            ),
                            onChanged: (value) {
                              if (_pinError.isNotEmpty) {
                                setState(() => _pinError = '');
                              }
                              final normalized =
                                  DamchinFormatters.normalizeAsciiDigits(value.trim());
                              if (normalized.length == 4) {
                                _verifyPin();
                              }
                            },
                            onSubmitted: (_) => _verifyPin(),
                          ),
                        ),
                      ),
                      if (_pinError.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          _pinError,
                          style: context.textTheme.labelSmall?.copyWith(color: DamchinColors.urgentCoral),
                        ),
                      ],
                      const SizedBox(height: 14),
                      SizedBox(
                        width: 220,
                        child: Damchin3DButton(
                          label: isFa ? 'باز کردن با پین' : 'Unlock with PIN',
                          onPressed: _verifyPin,
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (bioEnabled &&
                        _canUseBiometrics &&
                        (!bothMethodsAvailable || _selectedMode == _LockInputMode.biometric))
                      DamchinTapScale(
                        key: const ValueKey('lock_biometric_cta'),
                        onTap: _attemptBiometricUnlock,
                        child: DarkGlassCard(
                          borderRadius: DamchinRadius.xl,
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                  color: DamchinColors.violetMid.withValues(alpha: 0.22),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: DamchinColors.violetBloom.withValues(alpha: 0.55),
                                  ),
                                ),
                                child: const Center(
                                  child: DamchinVectorIcon(DamchinAssets.vaultFingerprint, size: 30),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                isFa ? 'ورود با اثر انگشت / چهره' : 'Unlock with Biometrics',
                                textAlign: TextAlign.center,
                                style: context.textTheme.labelLarge?.copyWith(
                                  color: DamchinColors.pureWhite,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (bothMethodsAvailable && _selectedMode == _LockInputMode.pin)
                      DamchinTapScale(
                        key: const ValueKey('lock_quick_bio_pill'),
                        onTap: () {
                          setState(() => _selectedMode = _LockInputMode.biometric);
                          _attemptBiometricUnlock();
                        },
                        child: DarkGlassCard(
                          borderRadius: DamchinRadius.full,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const DamchinVectorIcon(DamchinAssets.vaultFingerprint, size: 22),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  isFa ? 'ورود با اثر انگشت / چهره' : 'Unlock with Biometrics',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.textTheme.labelMedium?.copyWith(color: DamchinColors.pureWhite),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LockMethodTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _LockMethodTab({
    super.key,
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: DamchinMotion.tabSwitch,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          gradient: isSelected ? DamchinColors.brandGradient : null,
          borderRadius: BorderRadius.circular(DamchinRadius.full),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected
                  ? DamchinColors.pureWhite
                  : DamchinColors.lavenderMuted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textTheme.labelSmall?.copyWith(
                  color: isSelected
                      ? DamchinColors.pureWhite
                      : DamchinColors.lavenderMuted,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
