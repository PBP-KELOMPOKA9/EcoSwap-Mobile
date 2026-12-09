import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:ecoswap_mobile/config/api_config.dart';
import 'package:ecoswap_mobile/models/ulasan.dart';
import 'package:ecoswap_mobile/services/http_client/client_stub.dart'
    if (dart.library.js_interop) 'package:ecoswap_mobile/services/http_client/client_web.dart';

class UlasanService {
  final CookieRequest request;
  UlasanService(this.request);

  void _cekError(dynamic res) {
    if (res is Map && res['detail'] != null) {
      throw Exception(res['detail']);
    }
  }

  Future<UlasanSummary> fetchUlasanBarang(int barangId) async {
    final res = await request.get(
      ApiConfig.url('/ulasan/api/barang/$barangId/'),
    );
    _cekError(res);
    return UlasanSummary.fromJson(res);
  }

  Future<UlasanSummary> fetchUlasanUser(int userId) async {
    final res = await request.get(ApiConfig.url('/ulasan/api/user/$userId/'));
    _cekError(res);
    return UlasanSummary.fromJson(res);
  }

  Future<UlasanSayaData> fetchUlasanSaya() async {
    final res = await request.get(ApiConfig.url('/ulasan/api/saya/'));
    _cekError(res);
    return UlasanSayaData.fromJson(res);
  }

  Future<Ulasan> simpanUlasan({
    int? ulasanId,
    int? barangId,
    required int rating,
    required String komentar,
    List<XFile> fotoBaru = const [],
    List<int> deletedImageIds = const [],
  }) async {
    final isEdit = ulasanId != null;
    final uri = Uri.parse(
      ApiConfig.url(
        isEdit ? '/ulasan/api/$ulasanId/' : '/ulasan/api/barang/$barangId/',
      ),
    );
    final req = http.MultipartRequest(isEdit ? 'POST' : 'POST', uri);

    // Pakai PATCH kalau edit
    final finalReq = isEdit ? http.MultipartRequest('PATCH', uri) : req;

    finalReq.headers['Accept'] = 'application/json';
    if (!kIsWeb) {
      final cookie = request.headers['cookie'];
      if (cookie != null) finalReq.headers['cookie'] = cookie;
    }

    finalReq.fields['rating'] = rating.toString();
    finalReq.fields['komentar'] = komentar;
    if (deletedImageIds.isNotEmpty) {
      finalReq.fields['deleted_images'] = deletedImageIds.join(',');
    }

    for (final foto in fotoBaru) {
      finalReq.files.add(
        http.MultipartFile.fromBytes(
          'gambar',
          await foto.readAsBytes(),
          filename: foto.name,
        ),
      );
    }

    final client = buatClient();
    final http.Response res;
    try {
      res = await http.Response.fromStream(await client.send(finalReq));
    } finally {
      client.close();
    }

    dynamic body;
    try {
      body = jsonDecode(res.body);
    } catch (_) {
      throw Exception(
        'Server tidak merespons dengan benar (${res.statusCode})',
      );
    }

    if (res.statusCode == 200 || res.statusCode == 201) {
      return Ulasan.fromJson(body);
    }
    throw Exception(_rangkumError(body));
  }

  Future<void> hapusUlasan(int ulasanId) async {
    final client = buatClient();
    try {
      final res = await client.delete(
        Uri.parse(ApiConfig.url('/ulasan/api/$ulasanId/')),
        headers: kIsWeb ? null : request.headers,
      );
      if (res.statusCode != 200 && res.statusCode != 204) {
        String pesan = 'Gagal menghapus ulasan';
        try {
          pesan = jsonDecode(res.body)['detail'] ?? pesan;
        } catch (_) {}
        throw Exception(pesan);
      }
    } finally {
      client.close();
    }
  }

  Future<dynamic> toggleLike(int ulasanId) async {
    final res = await request.post(
      ApiConfig.url('/ulasan/api/$ulasanId/like/'),
      {},
    );
    _cekError(res);
    return {
      'liked': res['liked'] == true,
      'total_likes': (res['total_likes'] as num?)?.toInt() ?? 0,
    };
  }

  String _rangkumError(dynamic body) {
    if (body is Map) {
      if (body['detail'] != null) return body['detail'].toString();
      final pesan = <String>[];
      body.forEach((_, value) {
        if (value is List) {
          pesan.addAll(value.map((e) => e.toString()));
        } else {
          pesan.add(value.toString());
        }
      });
      if (pesan.isNotEmpty) return pesan.join('\n');
    }
    return 'Gagal menyimpan ulasan';
  }
}
