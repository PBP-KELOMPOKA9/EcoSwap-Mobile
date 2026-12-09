import 'package:ecoswap_mobile/config/api_config.dart';

class FotoUlasan {
  final int id;
  final String gambar;

  FotoUlasan({required this.id, required this.gambar});

  factory FotoUlasan.fromJson(Map<String, dynamic> json) =>
      FotoUlasan(id: json['id'] ?? 0, gambar: json['gambar'] ?? '');

  Map<String, dynamic> toJson() => {'id': id, 'gambar': gambar};

  String get fullUrl =>
      gambar.startsWith('http') ? gambar : ApiConfig.url(gambar);
}

class Ulasan {
  final int id;
  final int barangId;
  final String barangJudul;
  final int userId;
  final String username;
  final int rating;
  final String komentar;
  final DateTime tanggalDibuat;
  int totalLikes;
  bool isLiked;
  final bool isOwner;
  final List<FotoUlasan> fotoTerlampir;

  Ulasan({
    required this.id,
    required this.barangId,
    required this.barangJudul,
    required this.userId,
    required this.username,
    required this.rating,
    required this.komentar,
    required this.tanggalDibuat,
    required this.totalLikes,
    required this.isLiked,
    required this.isOwner,
    required this.fotoTerlampir,
  });

  factory Ulasan.fromJson(Map<String, dynamic> json) => Ulasan(
    id: json['id'] ?? 0,
    barangId: json['barang_id'] ?? 0,
    barangJudul: json['barang_judul'] ?? '',
    userId: json['user_id'] ?? 0,
    username: json['username'] ?? '',
    rating: json['rating'] ?? 0,
    komentar: json['komentar'] ?? '',
    tanggalDibuat:
        DateTime.tryParse(json['tanggal_dibuat'] ?? '') ?? DateTime.now(),
    totalLikes: json['total_likes'] ?? 0,
    isLiked: json['is_liked'] ?? false,
    isOwner: json['is_owner'] ?? false,
    fotoTerlampir: (json['foto_terlampir'] as List? ?? [])
        .map((f) => FotoUlasan.fromJson(f))
        .toList(),
  );

  Map<String, dynamic> toJson() => {'rating': rating, 'komentar': komentar};

  String get tanggalLabel {
    const bulan = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final lokal = tanggalDibuat.toLocal();
    return '${lokal.day} ${bulan[lokal.month - 1]} ${lokal.year}';
  }
}

class UlasanSummary {
  final int totalUlasan;
  final double rataRata;
  final Map<int, int> bintangStats;
  final List<Ulasan> ulasanList;
  final int? barangId;
  final String? barangJudul;
  final int? pemilikId;

  UlasanSummary({
    required this.totalUlasan,
    required this.rataRata,
    required this.bintangStats,
    required this.ulasanList,
    this.barangId,
    this.barangJudul,
    this.pemilikId,
  });

  factory UlasanSummary.fromJson(Map<String, dynamic> json) {
    final rawStats = (json['bintang_stats'] as Map<String, dynamic>? ?? {});
    final parsedStats = <int, int>{
      for (int i = 5; i >= 1; i--) i: (rawStats['$i'] as num?)?.toInt() ?? 0,
    };

    return UlasanSummary(
      totalUlasan: json['total_ulasan'] ?? 0,
      rataRata: (json['rata_rata'] as num?)?.toDouble() ?? 0.0,
      bintangStats: parsedStats,
      ulasanList: (json['ulasan_list'] as List? ?? [])
          .map((u) => Ulasan.fromJson(u))
          .toList(),
      barangId: json['barang_id'],
      barangJudul: json['barang_judul'],
      pemilikId: json['pemilik_id'],
    );
  }
}

class UlasanSayaData {
  final UlasanSummary diterima;
  final List<Ulasan> diberikan;

  UlasanSayaData({required this.diterima, required this.diberikan});

  factory UlasanSayaData.fromJson(Map<String, dynamic> json) => UlasanSayaData(
    diterima: UlasanSummary.fromJson(
      (json['diterima'] as Map<String, dynamic>?) ?? {},
    ),
    diberikan: (json['diberikan'] as List? ?? [])
        .map((u) => Ulasan.fromJson(u))
        .toList(),
  );
}
