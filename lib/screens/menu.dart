import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/models/barang.dart';
import 'package:ecoswap_mobile/screens/login.dart';
import 'package:ecoswap_mobile/screens/register.dart';
import 'package:ecoswap_mobile/screens/profile.dart';
import 'package:ecoswap_mobile/screens/transaksi.dart';
import 'package:ecoswap_mobile/screens/main_shell.dart';
import 'package:ecoswap_mobile/screens/barang/form_barang_page.dart';
import 'package:ecoswap_mobile/screens/barang/detail_barang_page.dart';
import 'package:ecoswap_mobile/services/barang_service.dart';
import 'package:ecoswap_mobile/services/barang_events.dart';
import 'package:ecoswap_mobile/widgets/barang/barang_card.dart';
import 'package:ecoswap_mobile/screens/chat/notification_page.dart';
import 'package:ecoswap_mobile/services/chat_service.dart';

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategoryKey = '';
  String _searchQuery = '';
  late BarangService _service;
  Future<List<Barang>>? _futureBarang;
  int _jumlahNotifikasiBelumDibaca = 0;
  Timer? _timerNotifikasi;

  final List<MapEntry<String, String>> _categories = const [
    MapEntry('', 'Semua Barang'),
    MapEntry('buku', 'Buku'),
    MapEntry('furnitur', 'Furnitur'),
    MapEntry('pakaian', 'Pakaian'),
    MapEntry('peralatan_harian', 'Peralatan Harian'),
    MapEntry('elektronik', 'Elektronik'),
    MapEntry('lainnya', 'Lainnya'),
  ];

  @override
  void initState() {
    super.initState();
    _service = BarangService(context.read<CookieRequest>());
    _refreshBarang();

    // Ambil jumlah notifikasi saat halaman dibuka
    _muatJumlahNotifikasi();

    // Cek notifikasi baru setiap 5 detik
    _timerNotifikasi = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _muatJumlahNotifikasi(),
    );
  }

  void _refreshBarang() {
    setState(() {
      _futureBarang = _service.fetchKatalog(
        q: _searchQuery,
        kategori: _selectedCategoryKey,
      );
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _timerNotifikasi?.cancel();
    super.dispose();
  }

  void _pindahKeKatalogTab() {
    MainShell.of(context)?.pindahTab(1);
  }

  Future<void> _muatJumlahNotifikasi() async {
    try {
      final daftarNotifikasi = await ChatService.fetchNotifikasi();

      final jumlah = daftarNotifikasi
          .where((notifikasi) => !notifikasi.sudahDibaca)
          .length;

      if (!mounted) return;

      if (_jumlahNotifikasiBelumDibaca != jumlah) {
        setState(() {
          _jumlahNotifikasiBelumDibaca = jumlah;
        });
      }
    } catch (e) {
      // Gagal mengambil notifikasi tidak mengganggu halaman utama.
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();

    return Scaffold(
      backgroundColor: EcoColors.cream,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ===== HEADER BAR: LOGO & USER PROFILE / LOGIN =====
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Image.asset(
                    'assets/logo-ecoswap.png',
                    height: 36,
                    fit: BoxFit.contain,
                  ),
                  Row(
                    children: [
                      if (!request.loggedIn) ...[
                        // tombol masuk (sign in)
                        OutlinedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const LoginPage(),
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: EcoColors.green,
                            side: const BorderSide(color: EcoColors.green),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: const Text(
                            'Masuk',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const RegisterPage(),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: EcoColors.navy,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: const Text(
                            'Daftar',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ] else ...[
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const ProfilePage(),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE7F0DC),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Halo, ${LoginPage.currentUsername.isNotEmpty ? LoginPage.currentUsername : "EcoSwapper"}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: EcoColors.green,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],

                      // Tombol notifikasi transaksi
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: IconButton(
                          tooltip: 'Transaksi',
                          icon: const Icon(
                            Icons.notifications_none_rounded,
                            color: EcoColors.navy,
                            size: 22,
                          ),
                          onPressed: () {
                            if (!request.loggedIn) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Masuk dulu untuk melihat transaksi',
                                  ),
                                ),
                              );
                              return;
                            }

                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const TransaksiPage(),
                              ),
                            );
                          },
                        ),
                      ),

                      const SizedBox(width: 8),

                      // Tombol notifikasi chat
                      Stack(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: IconButton(
                              tooltip: 'Notifikasi chat',
                              icon: const Icon(
                                Icons.notifications_none_rounded,
                                color: EcoColors.navy,
                                size: 22,
                              ),
                              onPressed: () async {
                                if (!request.loggedIn) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Silahkan login terlebih dahulu untuk melihat notifikasi.',
                                      ),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                  return;
                                }

                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const NotificationPage(),
                                  ),
                                );

                                await _muatJumlahNotifikasi();
                              },
                            ),
                          ),
                          if (_jumlahNotifikasiBelumDibaca > 0)
                            Positioned(
                              right: 6,
                              top: 6,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  _jumlahNotifikasiBelumDibaca > 99
                                      ? '99+'
                                      : '$_jumlahNotifikasiBelumDibaca',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ===== SECTION 1: HERO BANNER (DARI SEKITAR, UNTUK SEKITAR) =====
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCEAC9),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'DARI SEKITAR, UNTUK SEKITAR',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                        color: EcoColors.green,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Barang Lama,',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        height: 1.15,
                        color: EcoColors.navy,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: EcoColors.lime,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'Cerita Baru.',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          height: 1.15,
                          color: EcoColors.navy,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Temukan barang layak pakai dari teman kampus dan penghuni kos di sekitarmu. Lebih hemat, lebih dekat, lebih ramah bumi.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Kotak Pencarian Kapsul Putih
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.search,
                            color: Colors.grey,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onSubmitted: (value) {
                                _searchQuery = value.trim();
                                _refreshBarang();
                              },
                              decoration: const InputDecoration(
                                hintText: 'Cari buku, rak, pakaian, atau barang lainnya',
                                hintStyle: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                              ),
                            ),
                          ),
                          ElevatedButton(
                            onPressed: () {
                              _searchQuery = _searchController.text.trim();
                              _refreshBarang();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: EcoColors.navy,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                            ),
                            child: const Text(
                              'Cari Barang',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Row(
                      children: [
                        Text(
                          'Dari teman sekitar kampus',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: EcoColors.navy,
                          ),
                        ),
                        SizedBox(width: 8),
                        Text('|', style: TextStyle(color: Colors.grey)),
                        SizedBox(width: 8),
                        Icon(Icons.check, size: 16, color: EcoColors.green),
                        SizedBox(width: 4),
                        Text(
                          'Gratis untuk mulai berbagi',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: EcoColors.green,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // ===== SECTION 2: JELAJAHI BARANG (PREVIEW KATALOG) =====
              const Text(
                'JELAJAHI BARANG YANG SUDAH DITAMBAHKAN',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                  color: EcoColors.green,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Temukan yang kamu butuhkan',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: EcoColors.navy,
                    ),
                  ),
                  TextButton(
                    onPressed: _pindahKeKatalogTab,
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Lihat semua',
                          style: TextStyle(
                            color: EcoColors.green,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        SizedBox(width: 2),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 16,
                          color: EcoColors.green,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Filter Kategori (Pills)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _categories.map((entry) {
                    final isSelected = _selectedCategoryKey == entry.key;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(entry.value),
                        selected: isSelected,
                        onSelected: (_) {
                          setState(() {
                            _selectedCategoryKey = entry.key;
                          });
                          _refreshBarang();
                        },
                        selectedColor: EcoColors.lime,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: EcoColors.navy,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                          side: BorderSide(
                            color: isSelected
                                ? EcoColors.lime
                                : Colors.grey.shade300,
                          ),
                        ),
                        showCheckmark: false,
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),

              // Grid Barang dari Server API
              FutureBuilder<List<Barang>>(
                future: _futureBarang,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: EcoColors.green,
                        ),
                      ),
                    );
                  }

                  final list = snapshot.data ?? [];
                  if (list.isEmpty) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.inbox_outlined,
                            size: 40,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Belum ada barang tersedia untuk kategori ini.',
                            style: TextStyle(fontSize: 13, color: Colors.grey),
                          ),
                        ],
                      ),
                    );
                  }

                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: list.length > 6 ? 6 : list.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.72,
                        ),
                    itemBuilder: (context, index) {
                      final barang = list[index];
                      return BarangCard(
                        barang: barang,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  DetailBarangPage(barangId: barang.id),
                            ),
                          );
                        },
                        onToggleWishlist: () async {
                          try {
                            final tersimpan = await _service.toggleWishlist(
                              barang.id,
                            );
                            setState(() {
                              barang.diWishlist = tersimpan;
                            });
                          } catch (_) {}
                        },
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 14),

              // Tombol Tampilkan Lebih Banyak
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _pindahKeKatalogTab,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: EcoColors.navy,
                    side: BorderSide(color: Colors.grey.shade300),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: const Text(
                    'Tampilkan Lebih Banyak',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // ===== SECTION 3: LANGKAH-LANGKAH (3 LANGKAH UNTUK BERBAGI) =====
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE7F0DC),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'MUDAH DAN BERDAMPAK',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: EcoColors.green,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Tiga langkah untuk berbagi',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: EcoColors.navy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Berikan kesempatan kedua untuk barangmu tanpa proses yang rumit.',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                    const SizedBox(height: 20),

                    // Langkah 01
                    _buildLangkahCard(
                      number: '01',
                      icon: Icons.center_focus_weak_rounded,
                      iconBg: EcoColors.lime,
                      iconColor: EcoColors.navy,
                      title: 'Foto barangmu',
                      description: 'Ambil foto yang jelas dan ceritakan kondisi barang dengan jujur.',
                    ),
                    const SizedBox(height: 14),

                    // Langkah 02
                    _buildLangkahCard(
                      number: '02',
                      icon: Icons.north_east_rounded,
                      iconBg: EcoColors.green,
                      iconColor: Colors.white,
                      title: 'Pilih donasi atau jual',
                      description: 'Berikan gratis atau tentukan harga ramah kantong untuk komunitas.',
                    ),
                    const SizedBox(height: 14),

                    // Langkah 03
                    _buildLangkahCard(
                      number: '03',
                      icon: Icons.location_city_rounded,
                      iconBg: EcoColors.navy,
                      iconColor: Colors.white,
                      title: 'Janjian di sekitar',
                      description: 'Atur waktu dan lokasi temu yang aman di area kampus atau kos.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // ===== SECTION 4: CTA BANNER (DAMPAK KOMUNITAS) =====
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: EcoColors.navy,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PUNYA BARANG TAK TERPAKAI?',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                        color: EcoColors.lime,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Jangan disimpan, bagikan.',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Barang sederhana darimu mungkin sedang sangat dibutuhkan orang lain. Mulai berbagi dan buat ruang baru hari ini.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Tombol Pasang Barang
                    ElevatedButton(
                      onPressed: () async {
                        if (!request.loggedIn) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Masuk dulu untuk memasang barang'),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }
                        final tersimpan = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const FormBarangPage(),
                          ),
                        );
                        if (tersimpan == true) {
                          BarangEvents.beritahu();
                          _refreshBarang();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: EcoColors.lime,
                        foregroundColor: EcoColors.navy,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Tambah Barang Sekarang',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(width: 6),
                          Icon(Icons.arrow_forward_rounded, size: 18),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Card Dampak Komunitas Bulan Ini
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.15),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'DAMPAK KOMUNITAS BULAN INI',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.8,
                              color: EcoColors.lime,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            '50+',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          const Text(
                            'barang mendapat rumah baru',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Progress bar
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: 0.65,
                              minHeight: 6,
                              backgroundColor: Colors.white24,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                EcoColors.lime,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // Helper Card untuk 3 Langkah Berbagi
  Widget _buildLangkahCard({
    required String number,
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: EcoColors.cream,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: EcoColors.navy,
                      ),
                    ),
                    Text(
                      number,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: EcoColors.green,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
