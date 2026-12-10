import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const supportedLanguageCodes = {'en', 'fr', 'ar'};
const supportedAppLocales = [Locale('en'), Locale('fr'), Locale('ar')];
const languagePreferenceKey = 'safra.language';

final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

class LocaleController extends Cubit<Locale?> {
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
    emit(Locale(languageCode));
    await _preferences?.setString(languagePreferenceKey, languageCode);
  }

  Future<void> useDeviceLanguage() async {
    if (state != null) emit(null);
    await _preferences?.remove(languagePreferenceKey);
  }
}
