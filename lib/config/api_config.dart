class ApiConfig {
  // true  -> pakai server lokal (python manage.py runserver) lewat emulator android
  // false -> pakai server pws (dipakai buat apk final)
  static const bool pakaiLokal = true;

  // 10.0.2.2 = "localhost"-nya laptop kalau diakses dari emulator android
  static const String _lokal = 'http://10.0.2.2:8000';
  static const String _pws = 'https://cheryl-mahira-ecoswap.pws.cs.ui.ac.id';

  static String get baseUrl => pakaiLokal ? _lokal : _pws;

  static String url(String path) => '$baseUrl$path';
}