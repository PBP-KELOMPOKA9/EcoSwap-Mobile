import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/models/ulasan.dart';
import 'package:ecoswap_mobile/services/ulasan_service.dart';
import 'package:ecoswap_mobile/widgets/ulasan/ulasan_widgets.dart';
import 'package:ecoswap_mobile/screens/ulasan/form_ulasan_page.dart';

class DaftarUlasanPage extends StatefulWidget {
  final int? barangId;
  final String? barangJudul;
  final int? userId;
  final String? username;

  const DaftarUlasanPage.barang({
    super.key,
    required int this.barangId,
    this.barangJudul,
  }) : userId = null,
       username = null;

  const DaftarUlasanPage.pengguna({
    super.key,
    required int this.userId,
    this.username,
  }) : barangId = null,
       barangJudul = null;

  bool get isModeBarang => barangId != null;

  @override
  State<DaftarUlasanPage> createState() => _DaftarUlasanPageState();
}

class _DaftarUlasanPageState extends State<DaftarUlasanPage> {
  late final UlasanService _service;
  UlasanSummary? _summary;
  bool _loading = true;
  String? _error;
  int? _filterBintang; // null = semua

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
      final data = widget.isModeBarang
          ? await _service.fetchUlasanBarang(widget.barangId!)
          : await _service.fetchUlasanUser(widget.userId!);
      if (!mounted) return;
      setState(() {
        _summary = data;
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

  Future<void> _tulisUlasan() async {
    final berhasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => FormUlasanPage(
          barangId: widget.barangId,
          barangJudul: widget.barangJudul ?? _summary?.barangJudul,
        ),
      ),
    );
    if (berhasil == true) _muat();
  }

  Future<void> _editUlasan(Ulasan ulasan) async {
    final berhasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => FormUlasanPage(ulasan: ulasan)),
    );
    if (berhasil == true) _muat();
  }

  Future<void> _hapusUlasan(Ulasan ulasan) async {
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
      await _service.hapusUlasan(ulasan.id);
      if (!mounted) return;
      _snack('Ulasan berhasil dihapus');
      _muat();
    } catch (e) {
      if (!mounted) return;
      _snack(e.toString().replaceFirst('Exception: ', ''), error: true);
    }
  }

  Future<void> _toggleLike(Ulasan ulasan) async {
    final prevLiked = ulasan.isLiked;
    final prevCount = ulasan.totalLikes;
    setState(() {
      ulasan.isLiked = !prevLiked;
      ulasan.totalLikes = prevLiked ? prevCount - 1 : prevCount + 1;
    });
    try {
      final res = await _service.toggleLike(ulasan.id);
      if (!mounted) return;
      setState(() {
        ulasan.isLiked = res['liked'] == true;
        ulasan.totalLikes = res['total_likes'] ?? prevCount;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        ulasan.isLiked = prevLiked;
        ulasan.totalLikes = prevCount;
      });
      _snack('Masuk dulu untuk menyukai ulasan', error: true);
    }
  }

  Widget _chipFilter(String label, int? nilai) {
    final aktif = _filterBintang == nilai;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: aktif,
        onSelected: (_) => setState(() => _filterBintang = nilai),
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

  @override
  Widget build(BuildContext context) {
    final title = widget.isModeBarang
        ? 'Ulasan Barang'
        : 'Ulasan ${widget.username ?? 'Pengguna'}';

    final semuaUlasan = _summary?.ulasanList ?? [];
    final ulasanTampil = _filterBintang == null
        ? semuaUlasan
        : semuaUlasan.where((u) => u.rating == _filterBintang).toList();

    return Scaffold(
      backgroundColor: EcoColors.cream,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: EcoColors.navy,
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: RefreshIndicator(
        color: EcoColors.green,
        onRefresh: _muat,
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: EcoColors.green),
              )
            : _error != null
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(32),
                children: [
                  const SizedBox(height: 80),
                  const Icon(
                    Icons.cloud_off_rounded,
                    size: 48,
                    color: EcoColors.green,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: EcoColors.navy),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: EcoColors.green,
                      ),
                      onPressed: _muat,
                      child: const Text('Coba lagi'),
                    ),
                  ),
                ],
              )
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  if (_summary != null) RingkasanRatingCard(summary: _summary!),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _chipFilter('Semua', null),
                        for (int b = 5; b >= 1; b--) _chipFilter('$b ★', b),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (ulasanTampil.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 40,
                        horizontal: 20,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: EcoColors.border),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.rate_review_outlined,
                            size: 44,
                            color: EcoColors.green,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _filterBintang == null
                                ? 'Belum ada ulasan.'
                                : 'Belum ada ulasan bintang $_filterBintang.',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: EcoColors.navy,
                            ),
                          ),
                          if (widget.isModeBarang &&
                              _filterBintang == null) ...[
                            const SizedBox(height: 4),
                            const Text(
                              'Jadilah yang pertama membagikan pengalamanmu!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: EcoColors.muted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    )
                  else
                    for (final u in ulasanTampil)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: UlasanCard(
                          ulasan: u,
                          tampilkanNamaBarang: !widget.isModeBarang,
                          onToggleLike: () => _toggleLike(u),
                          onEdit: u.isOwner ? () => _editUlasan(u) : null,
                          onHapus: u.isOwner ? () => _hapusUlasan(u) : null,
                        ),
                      ),
                ],
              ),
      ),
      bottomNavigationBar: widget.isModeBarang
          ? Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: EcoColors.border)),
              ),
              child: SafeArea(
                top: false,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: EcoColors.green,
                    minimumSize: const Size.fromHeight(48),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: _tulisUlasan,
                  icon: const Icon(Icons.rate_review_outlined),
                  label: const Text(
                    'Tulis Ulasan',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}
