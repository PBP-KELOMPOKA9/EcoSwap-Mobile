import 'package:ecoswap_mobile/config/api_config.dart';
import 'package:ecoswap_mobile/models/barang.dart';

// ringkasan barang yang ditempel di setiap transaksi
class BarangTransaksi {
  final int id;
  final String judul;
  final String tipe;
  final String tipeLabel;
  final int harga;
  final String status;
  final String fotoUrl;
  final String metodePengambilanLabel;
  final String lokasiNama;
  final String lokasiAlamat;

  BarangTransaksi({
    required this.id,
    required this.judul,
    required this.tipe,
    required this.tipeLabel,
    required this.harga,
    required this.status,
    required this.fotoUrl,
    this.metodePengambilanLabel = '',
    this.lokasiNama = '',
    this.lokasiAlamat = '',
  });

  factory BarangTransaksi.fromJson(Map<String, dynamic> json) => BarangTransaksi(
        id: json['id'],
        judul: json['judul'] ?? '',
        tipe: json['tipe'] ?? '',
        tipeLabel: json['tipe_label'] ?? '',
        harga: json['harga'] ?? 0,
        status: json['status'] ?? '',
        fotoUrl: json['foto_url'] ?? '',
        metodePengambilanLabel: json['metode_pengambilan_label'] ?? '',
        lokasiNama: json['lokasi'] is Map ? (json['lokasi']['nama_tempat'] ?? '') : '',
        lokasiAlamat: json['lokasi'] is Map ? (json['lokasi']['alamat_lengkap'] ?? '') : '',
      );

  String get hargaLabel =>
      tipe == 'donasi' || harga == 0 ? 'Gratis' : formatRupiah(harga);

  String? get fotoLengkap => fotoUrl.isEmpty
      ? null
      : (fotoUrl.startsWith('http') ? fotoUrl : ApiConfig.url(fotoUrl));
}

// data singkat pengguna (pemilik / pemohon)
class UserTransaksi {
  final int id;
  final String username;
  final String nama;
  final String nomorTelepon;
  final String domisili;

  UserTransaksi({
    required this.id,
    required this.username,
    required this.nama,
    required this.nomorTelepon,
    required this.domisili,
  });

  factory UserTransaksi.fromJson(Map<String, dynamic> json) => UserTransaksi(
        id: json['id'],
        username: json['username'] ?? '',
        nama: json['nama'] ?? json['username'] ?? '',
        nomorTelepon: json['nomor_telepon'] ?? '',
        domisili: json['domisili'] ?? '',
      );
}

// info pembayaran simulasi (khusus barang jual)
// tahap: tidak_perlu, belum_bayar, menunggu_konfirmasi, lunas
class PembayaranInfo {
  final bool perlu;
  final String tahap;
  final bool lunas;
  final String metode;
  final String metodeLabel;
  final int total;
  final String buktiUrl;
  final String catatan;
  final DateTime? dibayarPada;

  PembayaranInfo({
    required this.perlu,
    required this.tahap,
    required this.lunas,
    required this.metode,
    required this.metodeLabel,
    required this.total,
    required this.buktiUrl,
    required this.catatan,
    required this.dibayarPada,
  });

  factory PembayaranInfo.fromJson(Map<String, dynamic> json) => PembayaranInfo(
        perlu: json['perlu'] == true,
        tahap: json['tahap'] ?? 'tidak_perlu',
        lunas: json['lunas'] == true,
        metode: json['metode'] ?? '',
        metodeLabel: json['metode_label'] ?? '',
        total: json['total'] ?? 0,
        buktiUrl: json['bukti_url'] ?? '',
        catatan: json['catatan'] ?? '',
        dibayarPada: DateTime.tryParse(json['dibayar_pada'] ?? '')?.toLocal(),
      );

  factory PembayaranInfo.kosong() => PembayaranInfo(
        perlu: false,
        tahap: 'tidak_perlu',
        lunas: false,
        metode: '',
        metodeLabel: '',
        total: 0,
        buktiUrl: '',
        catatan: '',
        dibayarPada: null,
      );

  String? get buktiLengkap => buktiUrl.isEmpty
      ? null
      : (buktiUrl.startsWith('http') ? buktiUrl : ApiConfig.url(buktiUrl));
}

class Transaksi {
  final int id;
  final String status;
  final String statusLabel;
  final String pesan;
  final String peran; // 'pemilik' atau 'pemohon'
  final BarangTransaksi barang;
  final UserTransaksi pemohon;
  final UserTransaksi pemilik;
  final List<String> aksi; // tombol yang boleh muncul: terima, tolak, batalkan, bayar, selesai
  final PembayaranInfo pembayaran;
  final DateTime createdAt;
  final DateTime updatedAt;

  Transaksi({
    required this.id,
    required this.status,
    required this.statusLabel,
    required this.pesan,
    required this.peran,
    required this.barang,
    required this.pemohon,
    required this.pemilik,
    required this.aksi,
    required this.pembayaran,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Transaksi.fromJson(Map<String, dynamic> json) => Transaksi(
        id: json['id'],
        status: json['status'] ?? '',
        statusLabel: json['status_label'] ?? '',
        pesan: json['pesan'] ?? '',
        peran: json['peran'] ?? '',
        barang: BarangTransaksi.fromJson(json['barang']),
        pemohon: UserTransaksi.fromJson(json['pemohon']),
        pemilik: UserTransaksi.fromJson(json['pemilik']),
        aksi: List<String>.from(json['aksi'] ?? const []),
        pembayaran: json['pembayaran'] is Map
            ? PembayaranInfo.fromJson(Map<String, dynamic>.from(json['pembayaran']))
            : PembayaranInfo.kosong(),
        createdAt:
            DateTime.tryParse(json['created_at'] ?? '')?.toLocal() ?? DateTime.now(),
        updatedAt:
            DateTime.tryParse(json['updated_at'] ?? '')?.toLocal() ?? DateTime.now(),
      );

  bool get isAktif => status == 'diajukan' || status == 'diterima';

  // lawan transaksi dari sudut pandang user yang lagi login
  UserTransaksi get partner => peran == 'pemilik' ? pemohon : pemilik;
}

class RingkasanTransaksi {
  final int total;
  final int menunggu;
  final int diterima;
  final int selesai;

  RingkasanTransaksi({
    required this.total,
    required this.menunggu,
    required this.diterima,
    required this.selesai,
  });

  factory RingkasanTransaksi.fromJson(Map<String, dynamic> json) =>
      RingkasanTransaksi(
        total: json['total'] ?? 0,
        menunggu: json['menunggu'] ?? 0,
        diterima: json['diterima'] ?? 0,
        selesai: json['selesai'] ?? 0,
      );
}

class DaftarTransaksi {
  final List<Transaksi> masuk;
  final List<Transaksi> pengajuan;
  final RingkasanTransaksi ringkasan;

  DaftarTransaksi({
    required this.masuk,
    required this.pengajuan,
    required this.ringkasan,
  });

  factory DaftarTransaksi.fromJson(Map<String, dynamic> json) => DaftarTransaksi(
        masuk: (json['masuk'] as List).map((e) => Transaksi.fromJson(e)).toList(),
        pengajuan:
            (json['pengajuan'] as List).map((e) => Transaksi.fromJson(e)).toList(),
        ringkasan: RingkasanTransaksi.fromJson(
            Map<String, dynamic>.from(json['ringkasan'] ?? const {})),
      );

  // riwayat = semua transaksi yang sudah tidak aktif, terbaru di atas
  List<Transaksi> get riwayat {
    final semua = [...masuk, ...pengajuan].where((t) => !t.isAktif).toList();
    semua.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return semua;
  }
}

// data profil user yang lagi login
class ProfilSaya {
  final int id;
  final String username;
  final String email;
  final String namaLengkap;
  final String nomorTelepon;
  final String fakultas;
  final String domisili;
  final String bio;
  final String fotoProfil;
  final int didonasikan;
  final int terjual;
  final int didapat;
  final int barangAktif;
  final double rating;
  final int jumlahUlasan;

  ProfilSaya({
    required this.id,
    required this.username,
    required this.email,
    required this.namaLengkap,
    required this.nomorTelepon,
    required this.fakultas,
    required this.domisili,
    required this.bio,
    required this.fotoProfil,
    required this.didonasikan,
    required this.terjual,
    required this.didapat,
    required this.barangAktif,
    required this.rating,
    required this.jumlahUlasan,
  });

  factory ProfilSaya.fromJson(Map<String, dynamic> json) {
    final s = Map<String, dynamic>.from(json['statistik'] ?? const {});
    return ProfilSaya(
      id: json['id'],
      username: json['username'] ?? '',
      email: json['email'] ?? '',
      namaLengkap: json['nama_lengkap'] ?? '',
      nomorTelepon: json['nomor_telepon'] ?? '',
      fakultas: json['fakultas'] ?? '',
      domisili: json['domisili'] ?? '',
      bio: json['bio'] ?? '',
      fotoProfil: json['foto_profil'] ?? '',
      didonasikan: s['didonasikan'] ?? 0,
      terjual: s['terjual'] ?? 0,
      didapat: s['didapat'] ?? 0,
      barangAktif: s['barang_aktif'] ?? 0,
      rating: (s['rating'] ?? 0).toDouble(),
      jumlahUlasan: s['jumlah_ulasan'] ?? 0,
    );
  }

  String get namaTampil => namaLengkap.trim().isNotEmpty ? namaLengkap.trim() : username;

  String? get fotoLengkap => fotoProfil.isEmpty
      ? null
      : (fotoProfil.startsWith('http') ? fotoProfil : ApiConfig.url(fotoProfil));
}