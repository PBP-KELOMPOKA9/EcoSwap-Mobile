import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:ecoswap_mobile/config/api_config.dart';
import 'package:ecoswap_mobile/models/barang.dart';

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
    final res = await http.delete(
      Uri.parse(ApiConfig.url('/api/barang/$id/')),
      headers: request.headers,
    );
    if (res.statusCode != 204) {
      String pesan = 'Gagal menghapus barang';
      try {
        pesan = jsonDecode(res.body)['detail'] ?? pesan;
      } catch (_) {}
      throw Exception(pesan);
    }
  }
}