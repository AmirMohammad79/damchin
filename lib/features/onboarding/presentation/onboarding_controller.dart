import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/settings/app_settings_provider.dart';

class OnboardingCompletedNotifier extends Notifier<bool> {
  static const _kHasSeenOnboarding = 'damchin_has_seen_onboarding';

  @override
  bool build() {
    final prefs = ref.read(sharedPreferencesProvider);
    return prefs.getBool(_kHasSeenOnboarding) ?? false;
  }

  Future<void> completeOnboarding() async {
    state = true;
    await ref.read(sharedPreferencesProvider).setBool(_kHasSeenOnboarding, true);
  }

  Future<void> resetOnboarding() async {
    state = false;
    await ref.read(sharedPreferencesProvider).setBool(_kHasSeenOnboarding, false);
  }
}

final onboardingCompletedProvider =
    NotifierProvider<OnboardingCompletedNotifier, bool>(
  OnboardingCompletedNotifier.new,
);
