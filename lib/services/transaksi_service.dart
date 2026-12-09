import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:ecoswap_mobile/config/api_config.dart';
import 'package:ecoswap_mobile/models/transaksi.dart';
import 'package:ecoswap_mobile/services/http_client/client_stub.dart'
    if (dart.library.js_interop) 'package:ecoswap_mobile/services/http_client/client_web.dart';

// semua pemanggilan api modul 2 (profil & transaksi) dikumpulin di sini
class TransaksiService {
  final CookieRequest request;
  TransaksiService(this.request);

  void _cekError(dynamic res) {
    if (res is Map && res['detail'] != null) {
      throw Exception(res['detail']);
    }
  }

  // ===== transaksi =====
  Future<DaftarTransaksi> fetchTransaksi() async {
    final res = await request.get(ApiConfig.url('/api/transaksi/'));
    _cekError(res);
    return DaftarTransaksi.fromJson(res);
  }

  Future<Transaksi> ajukan(int barangId, String pesan) async {
    final res = await request.post(
      ApiConfig.url('/api/transaksi/ajukan/$barangId/'),
      {'pesan': pesan},
    );
    _cekError(res);
    return Transaksi.fromJson(res);
  }

  // aksi: terima, tolak, batalkan, selesai. balikin pesan dari server
  Future<String> ubahStatus(int transaksiId, String aksi) async {
    final res = await request.post(
      ApiConfig.url('/api/transaksi/$transaksiId/$aksi/'),
      {},
    );
    _cekError(res);
    return (res['message'] ?? 'Status transaksi diperbarui').toString();
  }

  Future<Transaksi> fetchDetail(int transaksiId) async {
    final res = await request.get(ApiConfig.url('/api/transaksi/$transaksiId/'));
    _cekError(res);
    return Transaksi.fromJson(res);
  }

  // pembayaran simulasi: metode = cod, transfer, atau ewallet. bukti wajib selain cod
  Future<String> bayar(int transaksiId, String metode,
      {XFile? bukti, String catatan = ''}) async {
    final req = http.MultipartRequest(
        'POST', Uri.parse(ApiConfig.url('/api/transaksi/$transaksiId/bayar/')));
    if (!kIsWeb) {
      final cookie = request.headers['cookie'];
      if (cookie != null) req.headers['cookie'] = cookie;
    }
    req.fields['metode'] = metode;
    req.fields['catatan'] = catatan;
    if (bukti != null) {
      req.files.add(http.MultipartFile.fromBytes(
        'bukti',
        await bukti.readAsBytes(),
        filename: bukti.name,
      ));
    }
    final body = await _kirim(req);
    return (body['message'] ?? 'Pembayaran terkirim').toString();
  }

  // kirim multipart lalu baca json-nya, lempar pesan error yang enak dibaca
  Future<Map<String, dynamic>> _kirim(http.MultipartRequest req) async {
    final client = buatClient();
    final http.Response res;
    try {
      res = await http.Response.fromStream(await client.send(req));
    } finally {
      client.close();
    }
    dynamic body;
    try {
      body = jsonDecode(res.body);
    } catch (_) {
      throw Exception('Server tidak merespons dengan benar (${res.statusCode})');
    }
    if (res.statusCode >= 200 && res.statusCode < 300 && body is Map) {
      return Map<String, dynamic>.from(body);
    }
    throw Exception(body is Map && body['detail'] != null ? body['detail'] : 'Permintaan gagal');
  }

  // ===== profil =====
  Future<ProfilSaya> fetchProfil() async {
    final res = await request.get(ApiConfig.url('/api/profil/'));
    _cekError(res);
    return ProfilSaya.fromJson(res);
  }

  // dikirim multipart biar bisa sekalian bawa foto profil
  Future<ProfilSaya> simpanProfil(Map<String, String> data, {XFile? foto}) async {
    final req = http.MultipartRequest('PATCH', Uri.parse(ApiConfig.url('/api/profil/')));
    if (!kIsWeb) {
      final cookie = request.headers['cookie'];
      if (cookie != null) req.headers['cookie'] = cookie;
    }
    req.fields.addAll(data);
    if (foto != null) {
      req.files.add(http.MultipartFile.fromBytes(
        'foto_profil',
        await foto.readAsBytes(),
        filename: foto.name,
      ));
    }

    final client = buatClient();
    final http.Response res;
    try {
      res = await http.Response.fromStream(await client.send(req));
    } finally {
      client.close();
    }

    dynamic body;
    try {
      body = jsonDecode(res.body);
    } catch (_) {
      throw Exception('Server tidak merespons dengan benar (${res.statusCode})');
    }
    if (res.statusCode == 200) return ProfilSaya.fromJson(body);
    throw Exception(body is Map && body['detail'] != null
        ? body['detail']
        : 'Gagal menyimpan profil');
  }
}