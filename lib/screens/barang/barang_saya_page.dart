import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/models/barang.dart';
import 'package:ecoswap_mobile/services/barang_service.dart';
import 'package:ecoswap_mobile/services/barang_events.dart';
import 'package:ecoswap_mobile/widgets/barang/barang_card.dart';
import 'package:ecoswap_mobile/screens/barang/detail_barang_page.dart';
import 'package:ecoswap_mobile/screens/barang/form_barang_page.dart';

// halaman barang milik user, dibagi 3 tab sesuai status barang
class BarangSayaPage extends StatelessWidget {
  const BarangSayaPage({super.key});

  static const List<MapEntry<String, String>> _tabStatus = [
    MapEntry('tersedia', 'Tersedia'),
    MapEntry('dipesan', 'Dipesan'),
    MapEntry('selesai', 'Selesai'),
  ];

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: _tabStatus.length,
      child: Scaffold(
        backgroundColor: EcoColors.cream,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          foregroundColor: EcoColors.navy,
          title: const Text('Barang Saya',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          bottom: TabBar(
            labelColor: EcoColors.green,
            unselectedLabelColor: EcoColors.muted,
            indicatorColor: EcoColors.green,
            labelStyle: const TextStyle(fontWeight: FontWeight.w700),
            tabs: [for (final t in _tabStatus) Tab(text: t.value)],
          ),
        ),
        body: TabBarView(
          children: [
            for (final t in _tabStatus)
              _DaftarBarangSaya(status: t.key, label: t.value),
          ],
        ),
      ),
    );
  }
}

// isi satu tab: daftar barang dengan status tertentu
class _DaftarBarangSaya extends StatefulWidget {
  final String status;
  final String label;
  const _DaftarBarangSaya({required this.status, required this.label});

  @override
  State<_DaftarBarangSaya> createState() => _DaftarBarangSayaState();
}

class _DaftarBarangSayaState extends State<_DaftarBarangSaya> {
  late final BarangService _service;
  late Future<List<Barang>> _future;

  @override
  void initState() {
    super.initState();
    _service = BarangService(context.read<CookieRequest>());
    _future = _service.fetchBarangSaya(status: widget.status);
    // kalau ada barang diubah/dihapus di mana pun, tab ini ikut refresh
    BarangEvents.perubahan.addListener(_muatUlang);
  }

  @override
  void dispose() {
    BarangEvents.perubahan.removeListener(_muatUlang);
    super.dispose();
  }

  void _muatUlang() {
    if (!mounted) return;
    setState(() {
      _future = _service.fetchBarangSaya(status: widget.status);
    });
  }

  Future<void> _bukaDetail(Barang b) async {
    final berubah = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => DetailBarangPage(barangId: b.id)),
    );
    if (berubah == true) BarangEvents.beritahu();
  }

  Future<void> _edit(Barang b) async {
    final tersimpan = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => FormBarangPage(barang: b)),
    );
    if (tersimpan == true) BarangEvents.beritahu();
  }

  Future<void> _hapus(Barang b) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus barang?'),
        content: Text('"${b.judul}" akan dihapus permanen beserta fotonya.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    try {
      await _service.hapusBarang(b.id);
      BarangEvents.beritahu(); // semua tab + katalog ikut refresh
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Barang berhasil dihapus')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.toString().replaceFirst('Exception: ', '')),
        backgroundColor: Colors.red,
      ));
    }
  }

  Widget _kartu(Barang b) {
    return InkWell(
      onTap: () => _bukaDetail(b),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: EcoColors.border),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 76,
              child: FotoBarangBox(
                url: b.fotoUtama,
                height: 76,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    b.judul,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: EcoColors.navy),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    b.hargaLabel,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: EcoColors.green),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${b.kategoriLabel} · ${b.kondisiLabel}',
                    style: const TextStyle(fontSize: 12, color: EcoColors.muted),
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: EcoColors.muted),
              onSelected: (pilihan) {
                if (pilihan == 'edit') _edit(b);
                if (pilihan == 'hapus') _hapus(b);
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(children: [
                    Icon(Icons.edit_outlined, size: 20),
                    SizedBox(width: 10),
                    Text('Edit'),
                  ]),
                ),
                PopupMenuItem(
                  value: 'hapus',
                  child: Row(children: [
                    Icon(Icons.delete_outline, size: 20, color: Colors.red),
                    SizedBox(width: 10),
                    Text('Hapus', style: TextStyle(color: Colors.red)),
                  ]),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _pesanTengah(IconData icon, String teks, {Widget? tombol}) {
    // dibungkus ListView biar tetap bisa ditarik buat refresh
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 100),
        Icon(icon, size: 48, color: EcoColors.green),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(teks,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: EcoColors.navy)),
        ),
        if (tombol != null) ...[
          const SizedBox(height: 12),
          Center(child: tombol),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: EcoColors.green,
      onRefresh: () async {
        _muatUlang();
        try {
          await _future;
        } catch (_) {}
      },
      child: FutureBuilder<List<Barang>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: EcoColors.green));
          }
          if (snapshot.hasError) {
            return _pesanTengah(
              Icons.cloud_off_rounded,
              snapshot.error.toString().replaceFirst('Exception: ', ''),
              tombol: TextButton(
                onPressed: _muatUlang,
                child: const Text('Coba lagi'),
              ),
            );
          }
          final data = snapshot.data ?? [];
          if (data.isEmpty) {
            return _pesanTengah(Icons.inventory_2_outlined,
                'Belum ada barang dengan status ${widget.label.toLowerCase()}.');
          }
          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            itemCount: data.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) => _kartu(data[i]),
          );
        },
      ),
    );
  }
}