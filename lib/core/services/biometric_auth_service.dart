import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class BiometricAuthService {
  static const _kPinKey = 'damchin_local_vault_pin';

  final LocalAuthentication _localAuth = LocalAuthentication();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  Future<bool> canCheckBiometrics() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      final available = await _localAuth.canCheckBiometrics;
      return supported && available;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateBiometric({required String localizedReason}) async {
    try {
      return await _localAuth.authenticate(
        localizedReason: localizedReason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );
    } catch (_) {
      return false;
    }
  }

  Future<void> saveLocalPin(String pin) =>
      _secureStorage.write(key: _kPinKey, value: pin);

  Future<bool> hasLocalPin() async =>
      (await _secureStorage.read(key: _kPinKey)) != null;

  Future<bool> verifyLocalPin(String pin) async {
    final saved = await _secureStorage.read(key: _kPinKey);
    return saved != null && saved == pin;
  }

  Future<void> clearLocalPin() => _secureStorage.delete(key: _kPinKey);
}
