import 'package:flutter/foundation.dart' show kIsWeb;

class ApiConfig {
  // true  -> pakai server lokal (python manage.py runserver)
  // false -> pakai server pws (dipakai buat apk final)
  static const bool pakaiLokal = false;

  // chrome bisa langsung ke localhost
  // emulator android harus lewat 10.0.2.2 (= "localhost"-nya laptop)
  static String get _lokal =>
      kIsWeb ? 'http://localhost:8000' : 'http://10.0.2.2:8000';
  static const String _pws = 'https://cheryl-mahira-ecoswap.pws.cs.ui.ac.id';

  static String get baseUrl => pakaiLokal ? _lokal : _pws;

  static String url(String path) => '$baseUrl$path';
}