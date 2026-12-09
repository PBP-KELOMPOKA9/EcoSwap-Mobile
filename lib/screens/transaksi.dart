import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/models/transaksi.dart';
import 'package:ecoswap_mobile/services/barang_events.dart';
import 'package:ecoswap_mobile/services/transaksi_service.dart';
import 'package:ecoswap_mobile/widgets/barang/barang_card.dart';
import 'package:ecoswap_mobile/screens/detail_transaksi_page.dart';
import 'package:ecoswap_mobile/screens/pembayaran_page.dart';
import 'package:ecoswap_mobile/screens/ulasan/form_ulasan_page.dart';

// manajemen transaksi: permintaan masuk, pengajuan saya, dan riwayat
class TransaksiPage extends StatefulWidget {
  final int initialTab;
  const TransaksiPage({super.key, this.initialTab = 0});

  @override
  State<TransaksiPage> createState() => _TransaksiPageState();
}

class _TransaksiPageState extends State<TransaksiPage> {
  late final TransaksiService _service;
  DaftarTransaksi? _data;
  bool _loading = true;
  String? _error;
  final Set<int> _sedangProses = {}; // id transaksi yang tombolnya lagi loading

  @override
  void initState() {
    super.initState();
    _service = TransaksiService(context.read<CookieRequest>());
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _loading = _data == null;
      _error = null;
    });
    try {
      final hasil = await _service.fetchTransaksi();
      if (!mounted) return;
      setState(() {
        _data = hasil;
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

  // ===== aksi =====
  static const Map<String, String> _judulKonfirmasi = {
    'terima': 'Terima pengajuan ini?',
    'tolak': 'Tolak pengajuan ini?',
    'batalkan': 'Batalkan pengajuan?',
    'selesai': 'Tandai transaksi selesai?',
  };

  static const Map<String, String> _isiKonfirmasi = {
    'terima': 'Barang akan ditandai "Dipesan" dan pengajuan lain untuk barang ini otomatis ditolak.',
    'tolak': 'Pemohon akan melihat pengajuannya ditolak.',
    'batalkan': 'Kalau pengajuan sudah diterima, barang akan tersedia lagi untuk orang lain.',
    'selesai': 'Pastikan barang sudah diserahterimakan. Barang akan ditandai "Selesai".',
  };

  Future<void> _jalankan(Transaksi t, String aksi) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_judulKonfirmasi[aksi] ?? 'Lanjutkan?',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        content: Text(_isiKonfirmasi[aksi] ?? ''),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: (aksi == 'tolak' || aksi == 'batalkan')
                  ? Colors.red
                  : EcoColors.green,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ya, lanjut'),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    setState(() => _sedangProses.add(t.id));
    try {
      final pesan = await _service.ubahStatus(t.id, aksi);
      BarangEvents.beritahu(); // status barang ikut berubah, katalog & barang saya refresh
      await _muat();
      if (!mounted) return;
      _snack(pesan);
    } catch (e) {
      if (!mounted) return;
      _snack(e.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) setState(() => _sedangProses.remove(t.id));
    }
  }

  Future<void> _bayar(Transaksi t) async {
    final lunas = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PembayaranPage(transaksi: t)),
    );
    if (lunas == true) {
      BarangEvents.beritahu();
      await _muat();
    }
  }

  void _salinWa(UserTransaksi user) {
    if (user.nomorTelepon.isEmpty) {
      _snack('${user.nama} belum mengisi nomor WhatsApp di profilnya', error: true);
      return;
    }
    Clipboard.setData(ClipboardData(text: user.nomorTelepon));
    _snack('Nomor WhatsApp ${user.nama} (${user.nomorTelepon}) disalin');
  }

  void _snack(String teks, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(teks),
        backgroundColor: error ? Colors.red : EcoColors.navy,
      ));
  }

  Future<void> _bukaDetail(Transaksi t) async {
    final berubah = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => DetailTransaksiPage(transaksiId: t.id)),
    );
    if (berubah == true) BarangEvents.beritahu();
    _muat();
  }

  Future<void> _beriUlasan(Transaksi t) async {
    final berhasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => FormUlasanPage(
          barangId: t.barang.id,
          barangJudul: t.barang.judul,
        ),
      ),
    );
    if (berhasil == true && mounted) {
      _snack('Terima kasih atas ulasanmu!');
    }
  }

  // ===== potongan tampilan =====
  static Color _warnaStatus(String status) {
    switch (status) {
      case 'diajukan':
        return const Color(0xFFB7791F);
      case 'diterima':
        return EcoColors.green;
      case 'selesai':
        return EcoColors.navy;
      case 'ditolak':
        return const Color(0xFFC53030);
      default:
        return EcoColors.muted;
    }
  }

  Widget _badgeStatus(Transaksi t) {
    final warna = _warnaStatus(t.status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        t.statusLabel,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: warna),
      ),
    );
  }

  Widget _ringkasan() {
    final r = _data?.ringkasan;
    Widget kotak(String angka, String label, Color warna, IconData icon) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: EcoColors.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: warna.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 16, color: warna),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(angka,
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: EcoColors.navy)),
                    Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, color: EcoColors.muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Row(
        children: [
          kotak('${r?.menunggu ?? 0}', 'Menunggu', const Color(0xFFB7791F),
              Icons.hourglass_top_rounded),
          const SizedBox(width: 8),
          kotak('${r?.diterima ?? 0}', 'Diterima', EcoColors.green,
              Icons.handshake_outlined),
          const SizedBox(width: 8),
          kotak('${r?.selesai ?? 0}', 'Selesai', EcoColors.navy,
              Icons.check_circle_outline_rounded),
        ],
      ),
    );
  }

  Widget _tombolAksi(Transaksi t) {
    if (_sedangProses.contains(t.id)) {
      return const Padding(
        padding: EdgeInsets.only(top: 12),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5, color: EcoColors.green),
          ),
        ),
      );
    }

    final tombol = <Widget>[];
    void tambah(Widget w) {
      if (tombol.isNotEmpty) tombol.add(const SizedBox(width: 8));
      tombol.add(Expanded(child: w));
    }

    const bentuk = StadiumBorder();
    if (t.aksi.contains('tolak')) {
      tambah(OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFC53030),
          side: const BorderSide(color: Color(0xFFE5B4B4)),
          shape: bentuk,
        ),
        onPressed: () => _jalankan(t, 'tolak'),
        child: const Text('Tolak'),
      ));
    }
    if (t.aksi.contains('batalkan')) {
      tambah(OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: EcoColors.muted,
          side: const BorderSide(color: EcoColors.border),
          shape: bentuk,
        ),
        onPressed: () => _jalankan(t, 'batalkan'),
        child: const Text('Batalkan'),
      ));
    }
    if (t.status == 'diterima') {
      tambah(OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: EcoColors.green,
          side: const BorderSide(color: EcoColors.green),
          shape: bentuk,
        ),
        onPressed: () => _salinWa(t.partner),
        icon: const Icon(Icons.copy_rounded, size: 16),
        label: const Text('WhatsApp'),
      ));
    }
    if (t.aksi.contains('terima')) {
      tambah(FilledButton(
        style: FilledButton.styleFrom(backgroundColor: EcoColors.green, shape: bentuk),
        onPressed: () => _jalankan(t, 'terima'),
        child: const Text('Terima'),
      ));
    }
    if (t.aksi.contains('bayar')) {
      tambah(FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: EcoColors.lime,
          foregroundColor: EcoColors.navy,
          shape: bentuk,
        ),
        onPressed: () => _bayar(t),
        icon: const Icon(Icons.payments_outlined, size: 18),
        label: const Text('Bayar', style: TextStyle(fontWeight: FontWeight.w800)),
      ));
    }
    if (t.aksi.contains('konfirmasi_bayar')) {
      tambah(FilledButton(
        style: FilledButton.styleFrom(backgroundColor: EcoColors.green, shape: bentuk),
        onPressed: () => _bukaDetail(t),
        child: const Text('Cek Bukti Bayar'),
      ));
    }
    if (t.aksi.contains('selesai')) {
      tambah(FilledButton(
        style: FilledButton.styleFrom(backgroundColor: EcoColors.navy, shape: bentuk),
        onPressed: () => _jalankan(t, 'selesai'),
        child: const Text('Selesai'),
      ));
    }

    if (tombol.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(children: tombol),
    );
  }

  Widget _kartu(Transaksi t, {bool ringkas = false}) {
    final partner = t.partner;
    final labelPartner = t.peran == 'pemilik' ? 'Dari' : 'Pemilik';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: EcoColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => _bukaDetail(t),
            borderRadius: BorderRadius.circular(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 64,
                  child: FotoBarangBox(
                    url: t.barang.fotoLengkap,
                    height: 64,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          TipeBadge(tipe: t.barang.tipe, label: t.barang.tipeLabel),
                          const Spacer(),
                          _badgeStatus(t),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        t.barang.judul,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w800, color: EcoColors.navy),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$labelPartner: ${partner.nama}'
                        '${partner.domisili.isNotEmpty ? ' · ${partner.domisili}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: EcoColors.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (t.pembayaran.perlu && (t.status == 'diterima' || t.status == 'selesai'))
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: _infoBayar(t),
            ),
          if (!ringkas && t.pesan.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: EcoColors.cream,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '"${t.pesan}"',
                style: const TextStyle(
                    fontSize: 13, fontStyle: FontStyle.italic, color: Color(0xFF374151)),
              ),
            ),
          ],
          if (ringkas)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '${t.barang.hargaLabel} · ${_tanggal(t.updatedAt)}',
                style: const TextStyle(fontSize: 12, color: EcoColors.muted),
              ),
            ),
          if (!ringkas) _tombolAksi(t),
          if (ringkas && t.status == 'selesai' && t.peran == 'pemohon')
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: EcoColors.green,
                    side: const BorderSide(color: EcoColors.green),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () => _beriUlasan(t),
                  icon: const Icon(Icons.star_outline_rounded, size: 18),
                  label: const Text('Beri Ulasan',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _infoBayar(Transaksi t) {
    final p = t.pembayaran;
    final lunas = p.lunas;
    final warna = lunas ? EcoColors.green : const Color(0xFFB7791F);
    final teks = switch (p.tahap) {
      'lunas' => p.metode == 'cod'
          ? 'Bayar di tempat (COD) · ${t.barang.hargaLabel}'
          : 'Lunas via ${p.metodeLabel} · ${t.barang.hargaLabel}',
      'menunggu_konfirmasi' => t.peran == 'pemilik'
          ? 'Bukti bayar masuk, cek & konfirmasi'
          : 'Bukti terkirim, menunggu konfirmasi pemilik',
      _ => t.peran == 'pemohon'
          ? 'Selesaikan pembayaran ${t.barang.hargaLabel}'
          : 'Menunggu pembayaran dari pembeli',
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(lunas ? Icons.verified_rounded : Icons.schedule_rounded, size: 16, color: warna),
          const SizedBox(width: 8),
          Expanded(
            child: Text(teks,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: warna)),
          ),
        ],
      ),
    );
  }

  static String _tanggal(DateTime d) {
    const bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${d.day} ${bulan[d.month - 1]} ${d.year}';
  }

  Widget _kosong(IconData icon, String judul, String sub) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 70),
        Center(
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: const BoxDecoration(color: EcoColors.soft, shape: BoxShape.circle),
            child: Icon(icon, size: 34, color: EcoColors.green),
          ),
        ),
        const SizedBox(height: 14),
        Text(judul,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w800, color: EcoColors.navy)),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Text(sub,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: EcoColors.muted, height: 1.4)),
        ),
      ],
    );
  }

  Widget _daftar(List<Transaksi> list, Widget kosong, {bool ringkas = false}) {
    return RefreshIndicator(
      color: EcoColors.green,
      onRefresh: _muat,
      child: list.isEmpty
          ? kosong
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _kartu(list[i], ringkas: ringkas),
            ),
    );
  }

  Widget _isi() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: EcoColors.green));
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 44, color: EcoColors.green),
              const SizedBox(height: 10),
              Text(_error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: EcoColors.navy)),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: EcoColors.green),
                onPressed: _muat,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final data = _data!;
    final masukAktif = data.masuk.where((t) => t.isAktif).toList();
    final pengajuanAktif = data.pengajuan.where((t) => t.isAktif).toList();

    return Column(
      children: [
        _ringkasan(),
        Expanded(
          child: TabBarView(
            children: [
              _daftar(
                masukAktif,
                _kosong(Icons.move_to_inbox_outlined, 'Belum ada permintaan masuk',
                    'Kalau ada yang tertarik sama barangmu, permintaannya muncul di sini.'),
              ),
              _daftar(
                pengajuanAktif,
                _kosong(Icons.outbox_outlined, 'Belum ada pengajuan',
                    'Tekan "Ajukan Minat" di halaman detail barang untuk mulai bertukar.'),
              ),
              _daftar(
                data.riwayat,
                _kosong(Icons.history_rounded, 'Riwayat masih kosong',
                    'Transaksi yang selesai, ditolak, atau dibatalkan akan tersimpan di sini.'),
                ringkas: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final jumlahMasuk = _data?.masuk.where((t) => t.status == 'diajukan').length ?? 0;
    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialTab.clamp(0, 2),
      child: Scaffold(
        backgroundColor: EcoColors.cream,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          foregroundColor: EcoColors.navy,
          title: const Text('Transaksi',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          bottom: TabBar(
            labelColor: EcoColors.green,
            unselectedLabelColor: EcoColors.muted,
            indicatorColor: EcoColors.green,
            labelStyle: const TextStyle(fontWeight: FontWeight.w700),
            tabs: [
              Tab(text: jumlahMasuk > 0 ? 'Masuk ($jumlahMasuk)' : 'Masuk'),
              const Tab(text: 'Pengajuan'),
              const Tab(text: 'Riwayat'),
            ],
          ),
        ),
        body: _isi(),
      ),
    );
  }
}