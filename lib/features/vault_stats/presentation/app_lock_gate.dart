import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

class _DamchinAppLockGateState extends ConsumerState<DamchinAppLockGate>
    with WidgetsBindingObserver {
  bool _isLocked = false;
  bool _sessionUnlocked = false;
  bool _hasPinFallback = false;
  bool _canUseBiometrics = false;
  bool _isBiometricInFlight = false;
  DateTime? _backgroundedAt;
  String _pinError = '';
  final TextEditingController _pinController = TextEditingController();

  DateTime _now() => (widget.nowProvider ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
        });
      }
    } else if (state == AppLifecycleState.resumed) {
      var shouldLock = _isLocked;
      if (!shouldLock) {
        switch (settings.lockSessionMode) {
          case LockSessionMode.perSession:
            shouldLock = !_sessionUnlocked;
          case LockSessionMode.fiveMinutes:
            final bgAt = _backgroundedAt;
            if (bgAt != null &&
                _now().difference(bgAt) >= const Duration(minutes: 5)) {
              shouldLock = true;
            }
          case LockSessionMode.immediate:
            shouldLock = true;
        }
      }
      _backgroundedAt = null;

      if (shouldLock) {
        _lockAndPrompt();
      }
    }
  }

  Future<void> _evaluateLock() async {
    final settings = ref.read(appSettingsProvider);
    if (!settings.appLockEnabled || _sessionUnlocked) return;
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
      });
      return;
    }

    setState(() {
      _isLocked = true;
      _sessionUnlocked = false;
      _hasPinFallback = hasPin;
      _canUseBiometrics = canBio;
      _pinError = '';
    });

    if (settings.biometricLockEnabled && canBio) {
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
          _pinError = '';
        });
      }
    } finally {
      _isBiometricInFlight = false;
    }
  }

  Future<void> _verifyPin() async {
    final isFa = ref.read(appSettingsProvider).locale.languageCode == 'fa';
    final pin = _pinController.text.trim();
    if (pin.length < 4) return;
    final ok = await ref.read(biometricAuthServiceProvider).verifyLocalPin(pin);
    if (!mounted) return;
    if (ok) {
      _pinController.clear();
      setState(() {
        _isLocked = false;
        _sessionUnlocked = true;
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
                    const DamchinVectorIcon(DamchinAssets.brandVaultLogo, size: 72),
                    const SizedBox(height: 16),
                    Text(
                      isFa ? 'دم‌چین قفل است' : 'Damchin is Locked',
                      style: context.textTheme.headlineMedium?.copyWith(color: DamchinColors.pureWhite),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isFa
                          ? 'برای ادامه هویت خود را تایید کنید'
                          : 'Authenticate to continue',
                      textAlign: TextAlign.center,
                      style: context.textTheme.bodySmall?.copyWith(color: DamchinColors.lavenderMuted),
                    ),
                    const SizedBox(height: 28),
                    if (_hasPinFallback) ...[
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
                              if (value.trim().length == 4) {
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
                    if (bioEnabled && _canUseBiometrics)
                      DamchinTapScale(
                        onTap: _attemptBiometricUnlock,
                        child: DarkGlassCard(
                          borderRadius: DamchinRadius.full,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const DamchinVectorIcon(DamchinAssets.vaultFingerprint, size: 26),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  isFa ? 'ورود با اثر انگشت / چهره' : 'Unlock with Biometrics',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.textTheme.labelLarge?.copyWith(color: DamchinColors.pureWhite),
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
