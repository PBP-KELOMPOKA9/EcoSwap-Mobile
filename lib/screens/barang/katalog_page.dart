import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/models/barang.dart';
import 'package:ecoswap_mobile/services/barang_service.dart';
import 'package:ecoswap_mobile/widgets/barang/barang_card.dart';
import 'package:ecoswap_mobile/screens/barang/detail_barang_page.dart';
import 'package:ecoswap_mobile/services/barang_events.dart';

class KatalogPage extends StatefulWidget {
  const KatalogPage({super.key});

  @override
  State<KatalogPage> createState() => _KatalogPageState();
}

class _KatalogPageState extends State<KatalogPage> {
  final TextEditingController _searchController = TextEditingController();
  late BarangService _service;
  late Future<List<Barang>> _future;

  // filter yang lagi aktif ('' artinya semua)
  String _kategori = '';
  String _tipe = '';
  String _q = '';
  String _urut = 'terbaru';

  @override
  void initState() {
    super.initState();
    _service = BarangService(context.read<CookieRequest>());
    _future = _ambilData();
    // refresh otomatis kalau ada barang ditambah dari tombol + di navigasi bawah
    BarangEvents.perubahan.addListener(_muatUlang);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
    BarangEvents.perubahan.removeListener(_muatUlang);
  }

  Future<List<Barang>> _ambilData() {
    return _service.fetchKatalog(
        q: _q, kategori: _kategori, tipe: _tipe, urut: _urut);
  }

  // dipanggil tiap filter berubah atau layar ditarik ke bawah
  Future<void> _muatUlang() async {
    final future = _ambilData();
    setState(() => _future = future);
    try {
      await future;
    } catch (_) {
      // error sudah ditampilkan oleh FutureBuilder, di sini cukup ditangkap
    }
  }

  void _ubahFilter(VoidCallback ubah) {
    setState(() {
      ubah();
      _future = _ambilData();
    });
  }

  Future<void> _toggleWishlist(Barang barang) async {
    final sebelumnya = barang.diWishlist;
    setState(() => barang.diWishlist = !sebelumnya); // langsung berubah biar terasa cepat
    try {
      final tersimpan = await _service.toggleWishlist(barang.id);
      setState(() => barang.diWishlist = tersimpan);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(tersimpan
              ? '"${barang.judul}" disimpan ke wishlist'
              : '"${barang.judul}" dihapus dari wishlist'),
        ));
    } catch (e) {
      setState(() => barang.diWishlist = sebelumnya); // balikin kalau gagal
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(
          content: Text('Masuk dulu untuk menyimpan barang ke wishlist'),
          backgroundColor: Colors.red,
        ));
    }
  }

  Future<void> _bukaDetail(Barang barang) async {
    final adaPerubahan = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => DetailBarangPage(barangId: barang.id),
      ),
    );
    // kalau di detail ada yang berubah (wishlist / barang dihapus), refresh katalog
    if (adaPerubahan == true) _muatUlang();
  }

  Widget _chip(String label, bool aktif, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: aktif,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        selectedColor: EcoColors.green,
        backgroundColor: Colors.white,
        side: BorderSide(color: aktif ? EcoColors.green : EcoColors.border),
        shape: const StadiumBorder(),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: aktif ? Colors.white : EcoColors.navy,
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Barang bekas kos,',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: EcoColors.navy,
            ),
          ),
          Container(
            color: EcoColors.lime,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: const Text(
              'manfaat baru.',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: EcoColors.navy,
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (value) {
              _q = value.trim();
              _muatUlang();
            },
            decoration: InputDecoration(
              hintText: 'Cari barang',
              prefixIcon: const Icon(Icons.search, color: EcoColors.muted),
              suffixIcon: _q.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus pencarian',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _searchController.clear();
                        _q = '';
                        _muatUlang();
                      },
                    ),
              filled: true,
              fillColor: EcoColors.cream,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterBar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Row(
            children: [
              _chip('Semua', _kategori.isEmpty, () {
                _ubahFilter(() => _kategori = '');
              }),
              for (final k in pilihanKategori)
                _chip(k.value, _kategori == k.key, () {
                  _ubahFilter(() => _kategori = k.key);
                }),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
          child: Row(
            children: [
              _chip('Semua tipe', _tipe.isEmpty, () {
                _ubahFilter(() => _tipe = '');
              }),
              for (final t in pilihanTipe)
                _chip(t.value, _tipe == t.key, () {
                  _ubahFilter(() => _tipe = t.key);
                }),
              const Spacer(),
              _tombolUrut(),
            ],
          ),
        ),
      ],
    );
  }

  // tombol kecil buat ganti urutan katalog
  Widget _tombolUrut() {
    const pilihan = {
      'terbaru': 'Terbaru',
      'termurah': 'Termurah',
      'termahal': 'Termahal',
    };
    return PopupMenuButton<String>(
      initialValue: _urut,
      tooltip: 'Urutkan',
      onSelected: (nilai) {
        _ubahFilter(() => _urut = nilai);
      },
      itemBuilder: (context) => [
        for (final p in pilihan.entries)
          PopupMenuItem(
            value: p.key,
            child: Row(
              children: [
                Icon(
                  _urut == p.key ? Icons.check_rounded : null,
                  size: 18,
                  color: EcoColors.green,
                ),
                const SizedBox(width: 8),
                Text(p.value),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: EcoColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.swap_vert_rounded, size: 16, color: EcoColors.navy),
            const SizedBox(width: 4),
            Text(
              pilihan[_urut]!,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: EcoColors.navy,
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  // tampilan tengah layar untuk kosong / error, tetap bisa ditarik buat refresh
  Widget _pesanTengah(IconData icon, String judul, String sub, {Widget? aksi}) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(32, 60, 32, 32),
      children: [
        Icon(icon, size: 48, color: EcoColors.green),
        const SizedBox(height: 12),
        Text(judul,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w600, color: EcoColors.navy)),
        const SizedBox(height: 4),
        Text(sub,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: EcoColors.muted)),
        if (aksi != null) ...[const SizedBox(height: 16), Center(child: aksi)],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EcoColors.cream,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: EcoColors.navy,
        automaticallyImplyLeading: false,
        title: const Text('Katalog',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
      ),
      body: Column(
        children: [
          _header(),
          _filterBar(),
          Expanded(
            child: RefreshIndicator(
              color: EcoColors.green,
              onRefresh: _muatUlang,
              child: FutureBuilder<List<Barang>>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: EcoColors.green),
                    );
                  }
                  if (snapshot.hasError) {
                    return _pesanTengah(
                      Icons.wifi_off_rounded,
                      'Gagal memuat katalog',
                      'Cek koneksi internet atau server, lalu coba lagi.',
                      aksi: FilledButton(
                        style: FilledButton.styleFrom(
                            backgroundColor: EcoColors.green),
                        onPressed: _muatUlang,
                        child: const Text('Coba lagi'),
                      ),
                    );
                  }
                  final data = snapshot.data ?? [];
                  if (data.isEmpty) {
                    return _pesanTengah(
                      Icons.search_off_rounded,
                      'Barang tidak ditemukan',
                      'Coba kata kunci atau filter lain.',
                    );
                  }
                  return GridView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      mainAxisExtent: 250,
                    ),
                    itemCount: data.length,
                    itemBuilder: (context, i) => BarangCard(
                      barang: data[i],
                      onTap: () => _bukaDetail(data[i]),
                      onToggleWishlist: () => _toggleWishlist(data[i]),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}