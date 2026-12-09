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
  String _kondisi = '';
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

  Future<List<Barang>> _ambilData() async {
    final kondisi = _kondisi;
    final barang = await _service.fetchKatalog(
        q: _q, kategori: _kategori, tipe: _tipe, urut: _urut);
    if (kondisi.isEmpty) return barang;
    return barang.where((item) => item.kondisi == kondisi).toList();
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
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (value) {
                _q = value.trim();
                _muatUlang();
              },
              decoration: InputDecoration(
                hintText: 'Cari barang',
                prefixIcon: const Icon(
                  Icons.search,
                  color: EcoColors.muted,
                  size: 20,
                ),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.close, size: 18),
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
          ),
          const SizedBox(width: 8),
          Material(
            color: EcoColors.navy,
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: 'Filter katalog',
              onPressed: _bukaFilter,
              icon: const Icon(Icons.tune_rounded, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterBar() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: EcoColors.cream,
        border: Border(bottom: BorderSide(color: EcoColors.border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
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
    );
  }

  Future<void> _bukaFilter() async {
    var tipe = _tipe;
    var kondisi = _kondisi;
    final pilihan = await showModalBottomSheet<(String, String)>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: EcoColors.border,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Filter katalog',
                              style: TextStyle(
                                color: EcoColors.navy,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Tutup filter',
                            onPressed: () => Navigator.pop(sheetContext),
                            style: IconButton.styleFrom(
                              backgroundColor: EcoColors.cream,
                              foregroundColor: EcoColors.navy,
                            ),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      const Text(
                        'Pilih tipe dan kondisi barang yang kamu cari.',
                        style: TextStyle(
                          color: EcoColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tipe barang',
                        style: TextStyle(
                          color: EcoColors.navy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _pilihanFilter('Semua tipe', tipe.isEmpty, () {
                            setSheetState(() => tipe = '');
                          }),
                          for (final item in pilihanTipe)
                            _pilihanFilter(
                              item.value,
                              tipe == item.key,
                              () => setSheetState(() => tipe = item.key),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Kondisi barang',
                        style: TextStyle(
                          color: EcoColors.navy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _pilihanFilter('Semua kondisi', kondisi.isEmpty, () {
                            setSheetState(() => kondisi = '');
                          }),
                          for (final item in pilihanKondisi)
                            _pilihanFilter(
                              item.value,
                              kondisi == item.key,
                              () => setSheetState(() => kondisi = item.key),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Divider(height: 1, color: EcoColors.border),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 1,
                        child: OutlinedButton(
                          onPressed: () {
                            setSheetState(() {
                              tipe = '';
                              kondisi = '';
                            });
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: EcoColors.green,
                            side: const BorderSide(
                              color: EcoColors.green,
                              width: 1.5,
                            ),
                            minimumSize: const Size.fromHeight(48),
                            shape: const StadiumBorder(),
                          ),
                          child: const Text(
                            'Reset',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: () =>
                              Navigator.pop(sheetContext, (tipe, kondisi)),
                          style: FilledButton.styleFrom(
                            backgroundColor: EcoColors.green,
                            minimumSize: const Size.fromHeight(48),
                            shape: const StadiumBorder(),
                          ),
                          child: const Text(
                            'Terapkan filter',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (pilihan != null) {
      _ubahFilter(() {
        _tipe = pilihan.$1;
        _kondisi = pilihan.$2;
      });
    }
  }

  Widget _pilihanFilter(String label, bool aktif, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label),
      selected: aktif,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: EcoColors.green,
      backgroundColor: Colors.white,
      side: BorderSide(color: aktif ? EcoColors.green : EcoColors.border),
      shape: const StadiumBorder(),
      labelStyle: TextStyle(
        color: aktif ? Colors.white : EcoColors.navy,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _barisHasil(int jumlah) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Row(
        children: [
          Text(
            '$jumlah barang ditemukan',
            style: const TextStyle(fontSize: 12, color: EcoColors.muted),
          ),
          const Spacer(),
          _tombolUrut(),
        ],
      ),
    );
  }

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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Urutkan: ',
            style: TextStyle(fontSize: 12, color: EcoColors.navy),
          ),
          Text(
            pilihan[_urut]!,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: EcoColors.navy,
            ),
          ),
          const Icon(
            Icons.keyboard_arrow_down,
            size: 16,
            color: EcoColors.navy,
          ),
        ],
      ),
    );
  }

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
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            _filterBar(),
            Expanded(
              child: Container(
                color: EcoColors.cream,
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
                      return Column(
                        children: [
                          _barisHasil(0),
                          Expanded(
                            child: _pesanTengah(
                              Icons.search_off_rounded,
                              'Barang tidak ditemukan',
                              'Coba kata kunci atau filter lain.',
                            ),
                          ),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        _barisHasil(data.length),
                        Expanded(
                          child: GridView.builder(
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
                          ),
                        ),
                      ],
                    );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
