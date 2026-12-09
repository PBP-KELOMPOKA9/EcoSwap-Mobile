import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:ecoswap_mobile/config/api_config.dart';
import 'package:ecoswap_mobile/models/barang.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:ecoswap_mobile/services/http_client/client_stub.dart'
    if (dart.library.js_interop) 'package:ecoswap_mobile/services/http_client/client_web.dart';

// semua pemanggilan api modul 1 dikumpulin di sini
class BarangService {
  final CookieRequest request;
  BarangService(this.request);

  // django balikin {"detail": "..."} kalau ditolak (misal belum login / bukan pemilik)
  void _cekError(dynamic res) {
    if (res is Map && res['detail'] != null) {
      throw Exception(res['detail']);
    }
  }

  Future<List<Barang>> fetchKatalog({
    String q = '',
    String kategori = '',
    String tipe = '',
    String urut = 'terbaru',
  }) async {
    final params = <String, String>{'urut': urut};
    if (q.isNotEmpty) params['q'] = q;
    if (kategori.isNotEmpty) params['kategori'] = kategori;
    if (tipe.isNotEmpty) params['tipe'] = tipe;

    final uri = Uri.parse(ApiConfig.url('/api/barang/'))
        .replace(queryParameters: params);
    final res = await request.get(uri.toString());
    _cekError(res);
    return (res as List).map((e) => Barang.fromJson(e)).toList();
  }

  Future<Barang> fetchDetail(int id) async {
    final res = await request.get(ApiConfig.url('/api/barang/$id/'));
    _cekError(res);
    return Barang.fromJson(res);
  }

  // barang milik user yang lagi login, bisa difilter status (tersedia/dipesan/selesai)
  Future<List<Barang>> fetchBarangSaya({String status = ''}) async {
    String url = ApiConfig.url('/api/barang/saya/');
    if (status.isNotEmpty) url = '$url?status=$status';
    final res = await request.get(url);
    _cekError(res);
    return (res as List).map((e) => Barang.fromJson(e)).toList();
  }

  // daftar barang yang disimpan user ke wishlist
  Future<List<WishlistItem>> fetchWishlist() async {
    final res = await request.get(ApiConfig.url('/api/wishlist/'));
    _cekError(res);
    return (res as List).map((e) => WishlistItem.fromJson(e)).toList();
  }

  // balikin true kalau sekarang tersimpan di wishlist, false kalau baru dihapus
  Future<bool> toggleWishlist(int barangId) async {
    final res = await request.post(
      ApiConfig.url('/api/wishlist/$barangId/toggle/'),
      {},
    );
    _cekError(res);
    return res['tersimpan'] == true;
  }

  // hapus barang (hanya pemilik). pakai http biasa + cookie sesi karena CookieRequest belum punya delete
  Future<void> hapusBarang(int id) async {
    final client = buatClient();
    try {
      final res = await client.delete(
        Uri.parse(ApiConfig.url('/api/barang/$id/')),
        headers: kIsWeb ? null : request.headers,
      );
      if (res.statusCode != 204) {
        String pesan = 'Gagal menghapus barang';
        try {
          pesan = jsonDecode(res.body)['detail'] ?? pesan;
        } catch (_) {}
        throw Exception(pesan);
      }
    } finally {
      client.close();
    }
  }

  
  // tambah barang (id null) atau edit barang (id diisi). dikirim multipart biar bisa bawa foto
  Future<Barang> simpanBarang({
    int? id,
    required Map<String, String> data,
    List<XFile> fotoBaru = const [],
    List<int> hapusFotoIds = const [],
  }) async {
    final uri = Uri.parse(
      ApiConfig.url(id == null ? '/api/barang/' : '/api/barang/$id/'),
    );
    final req = http.MultipartRequest(id == null ? 'POST' : 'PATCH', uri);

    // di chrome cookie dibawa otomatis sama browser, ga boleh ditempel manual
    if (!kIsWeb) {
      final cookie = request.headers['cookie'];
      if (cookie != null) req.headers['cookie'] = cookie;
    }

    req.fields.addAll(data);
    if (hapusFotoIds.isNotEmpty) {
      req.fields['hapus_foto'] = hapusFotoIds.join(',');
    }
    for (final foto in fotoBaru) {
      req.files.add(http.MultipartFile.fromBytes(
        'foto',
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

    if (res.statusCode == 200 || res.statusCode == 201) {
      return Barang.fromJson(body);
    }
    throw Exception(_rangkumError(body));
  }

  // ubah {"harga": ["..."], "foto": ["..."]} jadi satu kalimat yang enak dibaca
  String _rangkumError(dynamic body) {
    if (body is Map) {
      if (body['detail'] != null) return body['detail'].toString();
      final pesan = <String>[];
      body.forEach((key, value) {
        if (value is List) {
          pesan.addAll(value.map((e) => e.toString()));
        } else {
          pesan.add(value.toString());
        }
      });
      if (pesan.isNotEmpty) return pesan.join('\n');
    }
    return 'Gagal menyimpan barang';
  }
}