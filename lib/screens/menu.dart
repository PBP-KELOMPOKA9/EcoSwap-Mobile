import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/models/barang.dart';
import 'package:ecoswap_mobile/screens/login.dart';
import 'package:ecoswap_mobile/screens/main_shell.dart';
import 'package:ecoswap_mobile/screens/register.dart';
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
    BarangEvents.perubahan.addListener(_refreshBarang);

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
    BarangEvents.perubahan.removeListener(_refreshBarang);
    super.dispose();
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

  Future<void> _bukaNotifikasi(CookieRequest request) async {
    if (!request.loggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masuk dulu untuk melihat notifikasi')),
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const NotificationPage()),
    );
    await _muatJumlahNotifikasi();
  }

  Widget _tombolNotifikasi(CookieRequest request) {
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            color: EcoColors.cream,
            shape: BoxShape.circle,
          ),
          child: IconButton(
            tooltip: 'Notifikasi',
            onPressed: () => _bukaNotifikasi(request),
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: EcoColors.navy,
              size: 22,
            ),
          ),
        ),
        if (_jumlahNotifikasiBelumDibaca > 0)
          Positioned(
            right: 6,
            top: 6,
            child: Container(
              padding: const EdgeInsets.all(3),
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
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _header(CookieRequest request) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Image.asset('assets/logo-ecoswap.png', height: 36, fit: BoxFit.contain),
        if (request.loggedIn) ...[
          Row(
            children: [
              Text(
                LoginPage.currentUsername.isNotEmpty
                    ? LoginPage.currentUsername
                    : 'EcoSwapper',
                style: const TextStyle(
                  color: EcoColors.navy,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 10),
              _tombolNotifikasi(request),
            ],
          ),
        ] else ...[
          Row(
            children: [
              OutlinedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginPage()),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: EcoColors.green,
                  side: const BorderSide(color: EcoColors.green, width: 1.5),
                  minimumSize: const Size(80, 44),
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'Masuk',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const RegisterPage()),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: EcoColors.green,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(78, 44),
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'Daftar',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _heroBanner(CookieRequest request) {
    final nama = LoginPage.currentUsername;
    final sapaan = request.loggedIn && nama.isNotEmpty
        ? 'Halo, $nama! Temukan barang layak pakai dari teman kampus dan kos sekitar.'
        : request.loggedIn
        ? 'Halo, EcoSwapper! Temukan barang layak pakai dari teman kampus dan kos sekitar.'
        : 'Temukan barang layak pakai dari teman kampus dan kos sekitar.';

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: EcoColors.green,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -20,
            right: -20,
            child: IgnorePointer(
              child: CustomPaint(
                size: const Size(140, 150),
                painter: _HeroRingsPainter(),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'DARI SEKITAR, UNTUK SEKITAR',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Barang Lama,',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  height: 1.05,
                ),
              ),
              const Text(
                'Cerita Baru.',
                style: TextStyle(
                  color: EcoColors.lime,
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                sapaan,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                height: 48,
                padding: const EdgeInsets.fromLTRB(12, 4, 5, 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.search, color: EcoColors.muted, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (value) {
                          _searchQuery = value.trim();
                          _refreshBarang();
                        },
                        decoration: const InputDecoration(
                          hintText: 'Cari buku, rak, pakaian...',
                          hintStyle: TextStyle(
                            fontSize: 12,
                            color: EcoColors.muted,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    SizedBox(
                      height: 38,
                      child: FilledButton(
                        onPressed: () {
                          _searchQuery = _searchController.text.trim();
                          _refreshBarang();
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: EcoColors.navy,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Cari',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kategoriChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _categories.map((entry) {
        final isSelected = _selectedCategoryKey == entry.key;
        return ChoiceChip(
          label: Text(entry.key.isEmpty ? 'Semua' : entry.value),
          selected: isSelected,
          onSelected: (_) {
            setState(() => _selectedCategoryKey = entry.key);
            _refreshBarang();
          },
          selectedColor: EcoColors.green,
          backgroundColor: Colors.white,
          side: BorderSide(
            color: isSelected ? EcoColors.green : EcoColors.border,
          ),
          shape: const StadiumBorder(),
          showCheckmark: false,
          labelStyle: TextStyle(
            color: isSelected ? Colors.white : EcoColors.navy,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        );
      }).toList(),
    );
  }

  Widget _gridBarang(List<Barang> list) {
    if (list.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Text(
          'Belum ada barang tersedia untuk kategori ini.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: EcoColors.muted),
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: list.length > 6 ? 6 : list.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 250,
      ),
      itemBuilder: (context, index) {
        final barang = list[index];
        return BarangCard(
          barang: barang,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DetailBarangPage(barangId: barang.id),
            ),
          ),
          onToggleWishlist: () async {
            try {
              final tersimpan = await _service.toggleWishlist(barang.id);
              if (!context.mounted) return;
              setState(() => barang.diWishlist = tersimpan);
            } catch (_) {
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Gagal memperbarui wishlist. Coba lagi.'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
        );
      },
    );
  }

  Widget _langkahBerbagi(String nomor, String judul) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: EcoColors.soft,
              shape: BoxShape.circle,
            ),
            child: Text(
              nomor,
              style: const TextStyle(
                color: EcoColors.green,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            judul,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10, color: EcoColors.navy),
          ),
        ],
      ),
    );
  }

  Widget _kartuAjakan(CookieRequest request) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: EcoColors.border),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PUNYA BARANG TAK TERPAKAI?',
            style: TextStyle(
              color: EcoColors.green,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Jangan disimpan, bagikan.',
            style: TextStyle(
              color: EcoColors.navy,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: BoxDecoration(
              color: EcoColors.cream,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _langkahBerbagi('1', 'Foto barang'),
                Container(width: 1, height: 38, color: EcoColors.border),
                _langkahBerbagi('2', 'Donasi atau jual'),
                Container(width: 1, height: 38, color: EcoColors.border),
                _langkahBerbagi('3', 'Janjian ketemu'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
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
                if (tersimpan == true) BarangEvents.beritahu();
              },
              style: FilledButton.styleFrom(
                backgroundColor: EcoColors.green,
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Tambah Barang',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();

    return Scaffold(
      backgroundColor: EcoColors.cream,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(request),
              const SizedBox(height: 20),
              _heroBanner(request),
              const SizedBox(height: 26),
              const Text(
                'BARU DITAMBAHKAN',
                style: TextStyle(
                  color: EcoColors.green,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Temukan barang yang kamu\nbutuhkan',
                style: TextStyle(
                  color: EcoColors.navy,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 12),
              _kategoriChips(),
              const SizedBox(height: 14),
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
                  if (snapshot.hasError) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'Barang belum dapat dimuat. Coba lagi sebentar.',
                        style: TextStyle(color: EcoColors.muted),
                      ),
                    );
                  }
                  return _gridBarang(snapshot.data ?? []);
                },
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => MainShell.of(context)?.pindahTab(1),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: EcoColors.green,
                    side: const BorderSide(color: EcoColors.green, width: 1.5),
                    minimumSize: const Size.fromHeight(48),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text(
                    'Lihat barang lainnya',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              _kartuAjakan(request),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroRingsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final center = Offset(size.width, 0);
    for (var radius = 36.0; radius <= 132; radius += 16) {
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
