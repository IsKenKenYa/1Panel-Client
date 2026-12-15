import 'package:onepanel_client/core/storage/preferences_store.dart';

class OnboardingService {
  static const String onboardingCompletedKey = 'onboarding_completed_v2';
  static const String coachServerAddKey = 'coachmark_server_add_v2';
  static const String coachServerCardKey = 'coachmark_server_card_v2';

  static const List<String> _legacyKeys = [
    'onboarding_completed_v1',
    'coachmark_server_add_v1',
    'coachmark_server_card_v1',
  ];

  Future<bool> shouldShowOnboarding() async {
    final prefs = await PreferencesStore.load();
    return !(prefs.getBool(onboardingCompletedKey) ?? false);
  }

  Future<void> completeOnboarding() async {
    final prefs = await PreferencesStore.load();
    await prefs.setBool(onboardingCompletedKey, true);
  }

  Future<bool> shouldShowCoach(String key) async {
    final prefs = await PreferencesStore.load();
    return !(prefs.getBool(key) ?? false);
  }

  Future<void> completeCoach(String key) async {
    final prefs = await PreferencesStore.load();
    await prefs.setBool(key, true);
  }

  Future<void> resetAll() async {
    final prefs = await PreferencesStore.load();
    const keys = [coachServerAddKey, coachServerCardKey, ..._legacyKeys, onboardingCompletedKey];
    try {
      for (final key in keys) {
        if (prefs.containsKey(key) && !await prefs.remove(key)) {
          throw StateError('无法保存引导设置');
        }
      }
    } catch (_) {
      await prefs.reload();
      rethrow;
    }
  }
}
