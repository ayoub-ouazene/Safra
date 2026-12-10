import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const supportedLanguageCodes = {'en', 'fr', 'ar'};
const supportedAppLocales = [Locale('en'), Locale('fr'), Locale('ar')];
const languagePreferenceKey = 'safra.language';

final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

final localeControllerProvider =
    StateNotifierProvider<LocaleController, Locale?>((ref) {
      return LocaleController(ref.watch(sharedPreferencesProvider));
    });

class LocaleController extends StateNotifier<Locale?> {
  LocaleController(this._preferences) : super(_savedLocale(_preferences));

  final SharedPreferences? _preferences;

  static Locale? _savedLocale(SharedPreferences? preferences) {
    final code = preferences?.getString(languagePreferenceKey);
    return supportedLanguageCodes.contains(code) ? Locale(code!) : null;
  }

  Future<void> setLanguage(String languageCode) async {
    if (!supportedLanguageCodes.contains(languageCode)) {
      throw ArgumentError.value(languageCode, 'languageCode');
    }
    if (state?.languageCode == languageCode) return;
    state = Locale(languageCode);
    await _preferences?.setString(languagePreferenceKey, languageCode);
  }

  Future<void> useDeviceLanguage() async {
    if (state != null) state = null;
    await _preferences?.remove(languagePreferenceKey);
  }
}
