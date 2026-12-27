import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

const supportedLanguageCodes = {'en', 'fr', 'ar'};
const supportedAppLocales = [Locale('en'), Locale('fr'), Locale('ar', 'DZ')];
const languagePreferenceKey = 'safra.language';

Future<void> initializeLanguage(
  SharedPreferences preferences,
  List<Locale> deviceLocales,
) async {
  if (supportedLanguageCodes.contains(
    preferences.getString(languagePreferenceKey),
  ))
    return;
  final initial = basicLocaleListResolution(deviceLocales, supportedAppLocales);
  await preferences.setString(languagePreferenceKey, initial.languageCode);
}

final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

final localeControllerProvider =
    StateNotifierProvider<LocaleController, Locale?>((ref) {
      return LocaleController(ref.watch(sharedPreferencesProvider));
    });

class LocaleController extends StateNotifier<Locale?> {
  LocaleController(this._preferences) : super(_savedLocale(_preferences)) {
    // Flutter may fall back to the generic Arabic date symbols.
    DateFormat.useNativeDigitsByDefaultFor('ar', false);
    DateFormat.useNativeDigitsByDefaultFor('ar_DZ', false);
  }

  final SharedPreferences? _preferences;

  String? _accountId;
  String get _key => _accountId == null
      ? languagePreferenceKey
      : '$languagePreferenceKey.$_accountId';

  void selectAccount(String? accountId) {
    if (_accountId == accountId) return;
    _accountId = accountId;
    final saved = _preferences?.getString(_key);
    state = supportedLanguageCodes.contains(saved)
        ? Locale(saved!)
        : _savedLocale(_preferences);
  }

  static Locale? _savedLocale(SharedPreferences? preferences) {
    final code = preferences?.getString(languagePreferenceKey);
    return supportedLanguageCodes.contains(code) ? Locale(code!) : null;
  }

  Future<void> setLanguage(String languageCode) async {
    if (!supportedLanguageCodes.contains(languageCode)) {
      throw ArgumentError.value(languageCode, 'languageCode');
    }
    if (state?.languageCode == languageCode &&
        _preferences?.getString(_key) == languageCode)
      return;
    state = Locale(languageCode);
    await _preferences?.setString(_key, languageCode);
  }
}
