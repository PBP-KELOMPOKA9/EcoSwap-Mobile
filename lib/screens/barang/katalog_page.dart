import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/models/barang.dart';
import 'package:ecoswap_mobile/services/barang_service.dart';
import 'package:ecoswap_mobile/widgets/barang/barang_card.dart';
import 'package:ecoswap_mobile/widgets/left_drawer.dart';
import 'package:ecoswap_mobile/screens/barang/detail_barang_page.dart';
import 'package:ecoswap_mobile/screens/barang/form_barang_page.dart';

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

  @override
  void initState() {
    super.initState();
    _service = BarangService(context.read<CookieRequest>());
    _future = _ambilData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<Barang>> _ambilData() {
    return _service.fetchKatalog(q: _q, kategori: _kategori, tipe: _tipe);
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

  Future<void> _tambahBarang() async {
    if (!context.read<CookieRequest>().loggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Masuk dulu untuk memasang barang'),
        backgroundColor: Colors.red,
      ));
      return;
    }
    final tersimpan = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const FormBarangPage()),
    );
    if (tersimpan == true) _muatUlang();
  }

  Widget _chip(String label, bool aktif, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: aktif,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        selectedColor: EcoColors.lime,
        backgroundColor: Colors.white,
        side: BorderSide(color: aktif ? EcoColors.lime : EcoColors.border),
        shape: const StadiumBorder(),
        labelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: EcoColors.navy,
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
                _kategori = '';
                _muatUlang();
              }),
              for (final k in pilihanKategori)
                _chip(k.value, _kategori == k.key, () {
                  _kategori = k.key;
                  _muatUlang();
                }),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
          child: Row(
            children: [
              _chip('Semua tipe', _tipe.isEmpty, () {
                _tipe = '';
                _muatUlang();
              }),
              for (final t in pilihanTipe)
                _chip(t.value, _tipe == t.key, () {
                  _tipe = t.key;
                  _muatUlang();
                }),
            ],
          ),
        ),
      ],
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
      drawer: const LeftDrawer(),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: EcoColors.green,
        foregroundColor: Colors.white,
        onPressed: _tambahBarang,
        icon: const Icon(Icons.add),
        label: const Text('Pasang Barang'),
      ),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: EcoColors.navy,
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
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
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