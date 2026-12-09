import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/models/ulasan.dart';
import 'package:ecoswap_mobile/services/ulasan_service.dart';
import 'package:ecoswap_mobile/widgets/ulasan/ulasan_widgets.dart';
import 'package:ecoswap_mobile/screens/ulasan/form_ulasan_page.dart';

class UlasanSayaPage extends StatefulWidget {
  const UlasanSayaPage({super.key});

  @override
  State<UlasanSayaPage> createState() => _UlasanSayaPageState();
}

class _UlasanSayaPageState extends State<UlasanSayaPage> {
  late final UlasanService _service;
  UlasanSayaData? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = UlasanService(context.read<CookieRequest>());
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _service.fetchUlasanSaya();
      if (!mounted) return;
      setState(() {
        _data = res;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  void _snack(String pesan, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(pesan),
          backgroundColor: error ? Colors.red : EcoColors.green,
        ),
      );
  }

  Future<void> _editUlasan(Ulasan u) async {
    final berhasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => FormUlasanPage(ulasan: u)),
    );
    if (berhasil == true) _muat();
  }

  Future<void> _hapusUlasan(Ulasan u) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus ulasan?'),
        content: const Text(
          'Ulasan ini beserta fotonya akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    try {
      await _service.hapusUlasan(u.id);
      if (!mounted) return;
      _snack('Ulasan berhasil dihapus');
      _muat();
    } catch (e) {
      if (!mounted) return;
      _snack(e.toString().replaceFirst('Exception: ', ''), error: true);
    }
  }

  Future<void> _toggleLike(Ulasan u) async {
    final prevLiked = u.isLiked;
    final prevCount = u.totalLikes;
    setState(() {
      u.isLiked = !prevLiked;
      u.totalLikes = prevLiked ? prevCount - 1 : prevCount + 1;
    });
    try {
      final res = await _service.toggleLike(u.id);
      if (!mounted) return;
      setState(() {
        u.isLiked = res['liked'] == true;
        u.totalLikes = res['total_likes'] ?? prevCount;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        u.isLiked = prevLiked;
        u.totalLikes = prevCount;
      });
      _snack('Gagal menyukai ulasan', error: true);
    }
  }

  Widget _kosong(String pesan) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(32),
    children: [
      const SizedBox(height: 90),
      const Icon(Icons.star_border_rounded, size: 48, color: EcoColors.green),
      const SizedBox(height: 12),
      Text(
        pesan,
        textAlign: TextAlign.center,
        style: const TextStyle(color: EcoColors.navy),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: EcoColors.cream,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          foregroundColor: EcoColors.navy,
          title: const Text(
            'Ulasan Saya',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
          bottom: const TabBar(
            labelColor: EcoColors.green,
            unselectedLabelColor: EcoColors.muted,
            indicatorColor: EcoColors.green,
            labelStyle: TextStyle(fontWeight: FontWeight.w700),
            tabs: [
              Tab(text: 'Diterima'),
              Tab(text: 'Diberikan'),
            ],
          ),
        ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(color: EcoColors.green),
              )
            : _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.cloud_off_rounded,
                        size: 48,
                        color: EcoColors.green,
                      ),
                      const SizedBox(height: 12),
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: EcoColors.green,
                        ),
                        onPressed: _muat,
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              )
            : TabBarView(
                children: [
                  // Tab 1: Ulasan diterima di barang milikku
                  RefreshIndicator(
                    color: EcoColors.green,
                    onRefresh: _muat,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      children: [
                        if (_data != null)
                          RingkasanRatingCard(summary: _data!.diterima),
                        const SizedBox(height: 14),
                        if (_data!.diterima.ulasanList.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 40),
                            child: Text(
                              'Belum ada ulasan untuk barangmu.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: EcoColors.muted),
                            ),
                          )
                        else
                          for (final u in _data!.diterima.ulasanList)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: UlasanCard(
                                ulasan: u,
                                tampilkanNamaBarang: true,
                                onToggleLike: () => _toggleLike(u),
                                onEdit: u.isOwner ? () => _editUlasan(u) : null,
                                onHapus: u.isOwner
                                    ? () => _hapusUlasan(u)
                                    : null,
                              ),
                            ),
                      ],
                    ),
                  ),

                  // Tab 2: Ulasan yang aku tulis
                  RefreshIndicator(
                    color: EcoColors.green,
                    onRefresh: _muat,
                    child: _data!.diberikan.isEmpty
                        ? _kosong(
                            'Kamu belum menulis ulasan.\nBuka detail barang atau riwayat transaksi untuk memberi ulasan.',
                          )
                        : ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                            itemCount: _data!.diberikan.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              final u = _data!.diberikan[i];
                              return UlasanCard(
                                ulasan: u,
                                tampilkanNamaBarang: true,
                                onToggleLike: () => _toggleLike(u),
                                onEdit: () => _editUlasan(u),
                                onHapus: () => _hapusUlasan(u),
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}
