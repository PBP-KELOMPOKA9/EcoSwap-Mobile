import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class LokasiPilihan {
  final String nama;
  final String alamat;
  final double latitude;
  final double longitude;

  const LokasiPilihan({
    required this.nama,
    required this.alamat,
    required this.latitude,
    required this.longitude,
  });
}

class LokasiService {
  static const _baseUrl = 'https://nominatim.openstreetmap.org';
  static const _headers = {
    'User-Agent': 'EcoSwapMobile/1.0',
    'Accept-Language': 'id',
  };
  static DateTime? _lastRequestAt;
  static Future<void> _requestQueue = Future<void>.value();

  static Future<List<LokasiPilihan>> cari(String query) {
    final uri = Uri.parse('$_baseUrl/search').replace(
      queryParameters: {
        'format': 'jsonv2',
        'q': query,
        'addressdetails': '1',
        'limit': '6',
      },
    );
    return _request(() async {
      final response = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        throw Exception('Pencarian lokasi gagal (${response.statusCode})');
      }

      final data = jsonDecode(response.body);
      if (data is! List) {
        throw const FormatException('Respons pencarian lokasi tidak valid');
      }
      return data.whereType<Map<String, dynamic>>().map(_fromJson).toList();
    });
  }

  static Future<LokasiPilihan> cariAlamat(double latitude, double longitude) {
    final uri = Uri.parse('$_baseUrl/reverse').replace(
      queryParameters: {
        'format': 'jsonv2',
        'lat': latitude.toString(),
        'lon': longitude.toString(),
        'addressdetails': '1',
      },
    );
    return _request(() async {
      final response = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        throw Exception('Alamat lokasi gagal dimuat (${response.statusCode})');
      }

      final data = jsonDecode(response.body);
      if (data is! Map<String, dynamic>) {
        throw const FormatException('Respons alamat lokasi tidak valid');
      }
      return _fromJson(data);
    });
  }

  static LokasiPilihan _fromJson(Map<String, dynamic> json) {
    final latitude = double.tryParse(json['lat']?.toString() ?? '');
    final longitude = double.tryParse(json['lon']?.toString() ?? '');
    if (latitude == null || longitude == null) {
      throw const FormatException('Koordinat lokasi tidak valid');
    }

    final fullAddress = json['display_name']?.toString().trim() ?? '';
    final name = (json['name']?.toString().trim().isNotEmpty ?? false)
        ? json['name'].toString().trim()
        : fullAddress.split(',').first.trim();

    if (name.isEmpty || fullAddress.isEmpty) {
      throw const FormatException('Alamat lokasi tidak ditemukan');
    }

    return LokasiPilihan(
      nama: name,
      alamat: fullAddress,
      latitude: latitude,
      longitude: longitude,
    );
  }

  static Future<T> _request<T>(Future<T> Function() operation) {
    final completer = Completer<T>();
    _requestQueue = _requestQueue.then((_) async {
      final lastRequestAt = _lastRequestAt;
      if (lastRequestAt != null) {
        final elapsed = DateTime.now().difference(lastRequestAt);
        if (elapsed < const Duration(seconds: 1)) {
          await Future<void>.delayed(const Duration(seconds: 1) - elapsed);
        }
      }
      _lastRequestAt = DateTime.now();
      try {
        completer.complete(await operation());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }
}
