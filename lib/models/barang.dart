import 'package:ecoswap_mobile/config/api_config.dart';

// pilihan kategori, kondisi, dan tipe (value = yang dikirim ke django, label = yang ditampilkan)
const List<MapEntry<String, String>> pilihanKategori = [
  MapEntry('buku', 'Buku'),
  MapEntry('furnitur', 'Furnitur'),
  MapEntry('pakaian', 'Pakaian'),
  MapEntry('peralatan_harian', 'Peralatan Harian'),
  MapEntry('elektronik', 'Elektronik'),
  MapEntry('lainnya', 'Lainnya'),
];

const List<MapEntry<String, String>> pilihanKondisi = [
  MapEntry('baru', 'Baru'),
  MapEntry('seperti_baru', 'Seperti Baru'),
  MapEntry('bekas_baik', 'Bekas Baik'),
  MapEntry('bekas_layak', 'Bekas Layak'),
];

const List<MapEntry<String, String>> pilihanTipe = [
  MapEntry('donasi', 'Donasi'),
  MapEntry('jual', 'Jual'),
];

// ubah angka jadi format rupiah, contoh 60000 -> Rp60.000
String formatRupiah(int angka) {
  final s = angka.toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return 'Rp$buf';
}

class FotoBarang {
  final int id;
  final String url;
  final int urutan;

  FotoBarang({required this.id, required this.url, required this.urutan});

  factory FotoBarang.fromJson(Map<String, dynamic> json) => FotoBarang(
        id: json['id'],
        url: json['url'] ?? '',
        urutan: json['urutan'] ?? 0,
      );

  Map<String, dynamic> toJson() => {'id': id, 'url': url, 'urutan': urutan};

  // url lengkap buat Image.network
  String get fullUrl => url.startsWith('http') ? url : ApiConfig.url(url);
}

class LokasiBarang {
  final String namaTempat;
  final String alamatLengkap;
  final double latitude;
  final double longitude;

  LokasiBarang({
    required this.namaTempat,
    required this.alamatLengkap,
    required this.latitude,
    required this.longitude,
  });

  factory LokasiBarang.fromJson(Map<String, dynamic> json) => LokasiBarang(
        namaTempat: json['nama_tempat'] ?? '',
        alamatLengkap: json['alamat_lengkap'] ?? '',
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'nama_tempat': namaTempat,
        'alamat_lengkap': alamatLengkap,
        'latitude': latitude,
        'longitude': longitude,
      };
}

class Barang {
  final int id;
  final String judul;
  final String deskripsi;
  final String kategori;
  final String kategoriLabel;
  final String kondisi;
  final String kondisiLabel;
  final String tipe;
  final String tipeLabel;
  final int harga;
  final String status;
  final String statusLabel;
  final String metodePengambilan;
  final String metodePengambilanLabel;
  final LokasiBarang? lokasi;
  final int pemilikId;
  final String pemilikUsername;
  final List<FotoBarang> foto;
  final bool isPemilik;
  bool diWishlist; // bukan final karena bisa berubah pas tombol hati ditekan
  final DateTime createdAt;

  Barang({
    required this.id,
    required this.judul,
    required this.deskripsi,
    required this.kategori,
    required this.kategoriLabel,
    required this.kondisi,
    required this.kondisiLabel,
    required this.tipe,
    required this.tipeLabel,
    required this.harga,
    required this.status,
    required this.statusLabel,
    required this.metodePengambilan,
    required this.metodePengambilanLabel,
    required this.lokasi,
    required this.pemilikId,
    required this.pemilikUsername,
    required this.foto,
    required this.isPemilik,
    required this.diWishlist,
    required this.createdAt,
  });

  factory Barang.fromJson(Map<String, dynamic> json) => Barang(
        id: json['id'],
        judul: json['judul'] ?? '',
        deskripsi: json['deskripsi'] ?? '',
        kategori: json['kategori'] ?? '',
        kategoriLabel: json['kategori_label'] ?? '',
        kondisi: json['kondisi'] ?? '',
        kondisiLabel: json['kondisi_label'] ?? '',
        tipe: json['tipe'] ?? '',
        tipeLabel: json['tipe_label'] ?? '',
        harga: json['harga'] ?? 0,
        status: json['status'] ?? '',
        statusLabel: json['status_label'] ?? '',
        metodePengambilan: json['metode_pengambilan'] ?? '',
        metodePengambilanLabel: json['metode_pengambilan_label'] ?? '',
        lokasi: json['lokasi'] == null
            ? null
            : LokasiBarang.fromJson(json['lokasi']),
        pemilikId: json['pemilik_id'] ?? 0,
        pemilikUsername: json['pemilik_username'] ?? '',
        foto: (json['foto'] as List? ?? [])
            .map((f) => FotoBarang.fromJson(f))
            .toList(),
        isPemilik: json['is_pemilik'] ?? false,
        diWishlist: json['di_wishlist'] ?? false,
        createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      );

  // field yang dikirim balik ke django pas tambah/edit
  Map<String, dynamic> toJson() => {
        'judul': judul,
        'deskripsi': deskripsi,
        'kategori': kategori,
        'kondisi': kondisi,
        'tipe': tipe,
        'harga': harga,
        'metode_pengambilan': metodePengambilan,
      };

  bool get isDonasi => tipe == 'donasi';
  bool get isTersedia => status == 'tersedia';
  String get hargaLabel => isDonasi || harga == 0 ? 'Gratis' : formatRupiah(harga);
  String? get fotoUtama => foto.isEmpty ? null : foto.first.fullUrl;
}

class WishlistItem {
  final int id;
  final Barang barang;
  final DateTime createdAt;

  WishlistItem({required this.id, required this.barang, required this.createdAt});

  factory WishlistItem.fromJson(Map<String, dynamic> json) => WishlistItem(
        id: json['id'],
        barang: Barang.fromJson(json['barang']),
        createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'barang': barang.toJson(),
        'created_at': createdAt.toIso8601String(),
      };
}