import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/models/barang.dart';
import 'package:ecoswap_mobile/models/transaksi.dart';
import 'package:ecoswap_mobile/services/barang_events.dart';
import 'package:ecoswap_mobile/services/transaksi_service.dart';
import 'package:ecoswap_mobile/widgets/barang/barang_card.dart';
import 'package:ecoswap_mobile/widgets/transaksi/status_timeline.dart';
import 'package:ecoswap_mobile/screens/pembayaran_page.dart';
import 'package:ecoswap_mobile/screens/barang/detail_barang_page.dart';
import 'package:ecoswap_mobile/screens/ulasan/form_ulasan_page.dart';

// detail satu transaksi: status, pembayaran, pihak lain, dan tombol aksinya
class DetailTransaksiPage extends StatefulWidget {
  final int transaksiId;
  const DetailTransaksiPage({super.key, required this.transaksiId});

  @override
  State<DetailTransaksiPage> createState() => _DetailTransaksiPageState();
}

class _DetailTransaksiPageState extends State<DetailTransaksiPage> {
  late final TransaksiService _service;
  Transaksi? _t;
  String? _error;
  bool _memproses = false;
  bool _adaPerubahan = false;

  @override
  void initState() {
    super.initState();
    _service = TransaksiService(context.read<CookieRequest>());
    _muat();
  }

  Future<void> _muat() async {
    try {
      final t = await _service.fetchDetail(widget.transaksiId);
      if (!mounted) return;
      setState(() {
        _t = t;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _snack(String teks, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(teks),
        backgroundColor: error ? Colors.red : EcoColors.navy,
      ));
  }

  static const Map<String, List<String>> _konfirmasi = {
    'terima': ['Terima pengajuan ini?', 'Barang jadi "Dipesan" dan pengajuan lain otomatis ditolak.'],
    'tolak': ['Tolak pengajuan ini?', 'Pemohon akan melihat pengajuannya ditolak.'],
    'batalkan': ['Batalkan pengajuan?', 'Kalau sudah diterima, barang akan tersedia lagi untuk orang lain.'],
    'konfirmasi_bayar': ['Pembayaran sudah masuk?', 'Pastikan bukti pembayaran sesuai sebelum menandai lunas.'],
    'selesai': ['Tandai transaksi selesai?', 'Pastikan barang sudah diserahterimakan.'],
  };

  Future<void> _aksi(String aksi) async {
    final teks = _konfirmasi[aksi] ?? ['Lanjutkan?', ''];
    final merah = aksi == 'tolak' || aksi == 'batalkan';
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(teks[0], style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        content: Text(teks[1]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: merah ? Colors.red : EcoColors.green),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ya, lanjut'),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    setState(() => _memproses = true);
    try {
      final pesan = await _service.ubahStatus(widget.transaksiId, aksi);
      _adaPerubahan = true;
      BarangEvents.beritahu();
      await _muat();
      if (mounted) _snack(pesan);
    } catch (e) {
      if (mounted) _snack(e.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  Future<void> _bayar() async {
    final t = _t;
    if (t == null) return;
    final lunas = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PembayaranPage(transaksi: t)),
    );
    if (lunas == true) {
      _adaPerubahan = true;
      BarangEvents.beritahu();
      await _muat();
    }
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

  void _salinWa(UserTransaksi u) {
    if (u.nomorTelepon.isEmpty) {
      _snack('${u.nama} belum mengisi nomor WhatsApp', error: true);
      return;
    }
    Clipboard.setData(ClipboardData(text: u.nomorTelepon));
    _snack('Nomor WhatsApp ${u.nama} disalin');
  }

  // ===== potongan tampilan =====
  static String _waktu(DateTime d) {
    const hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    const bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    final jam = '${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')}';
    return '${hari[d.weekday - 1]}, ${d.day} ${bulan[d.month - 1]}, $jam';
  }

  Widget _kartu(Widget child, {EdgeInsets padding = const EdgeInsets.all(14)}) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: EcoColors.border),
        ),
        child: child,
      );

  Widget _judul(String teks) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(teks,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: EcoColors.navy)),
      );

  Widget _pil(String teks, Color warna) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(999)),
        child: Text(teks,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white)),
      );

  Color _warnaStatus(String s) => switch (s) {
        'diajukan' => const Color(0xFFB7791F),
        'diterima' => EcoColors.green,
        'selesai' => EcoColors.navy,
        'ditolak' => const Color(0xFFC62828),
        _ => EcoColors.muted,
      };

  Widget _kartuBarang(Transaksi t) {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DetailBarangPage(barangId: t.barang.id)),
      ),
      borderRadius: BorderRadius.circular(16),
      child: _kartu(
        Row(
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
                  Row(children: [
                    _pil(t.barang.tipeLabel,
                        t.barang.tipe == 'donasi' ? EcoColors.green : EcoColors.navy),
                    const SizedBox(width: 6),
                    _pil(t.statusLabel, _warnaStatus(t.status)),
                  ]),
                  const SizedBox(height: 6),
                  Text(t.barang.judul,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600, color: EcoColors.navy)),
                  Text(t.barang.hargaLabel,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700, color: EcoColors.green)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: EcoColors.muted),
          ],
        ),
        padding: const EdgeInsets.all(12),
      ),
    );
  }

  // banner kuning/hijau yang ngasih tahu langkah berikutnya
  Widget? _banner(Transaksi t) {
    final p = t.pembayaran;
    final pemilik = t.peran == 'pemilik';
    String? tebal;
    String isi = '';
    bool hijau = false;

    if (t.status == 'diajukan') {
      tebal = pemilik ? 'Ada yang tertarik.' : 'Pengajuan terkirim.';
      isi = pemilik
          ? ' Terima atau tolak pengajuan untuk barangmu.'
          : ' Tunggu pemilik merespons pengajuanmu.';
    } else if (t.status == 'diterima') {
      if (p.tahap == 'belum_bayar') {
        tebal = pemilik ? 'Menunggu pembayaran.' : 'Pengajuanmu diterima.';
        isi = pemilik
            ? ' Pembeli belum menyelesaikan pembayaran.'
            : ' Selesaikan pembayaran supaya barang tetap untukmu.';
      } else if (p.tahap == 'menunggu_konfirmasi') {
        tebal = pemilik ? 'Bukti pembayaran masuk.' : 'Bukti terkirim.';
        isi = pemilik
            ? ' Cek bukti di bawah, lalu konfirmasi kalau dana sudah diterima.'
            : ' Menunggu pemilik mengecek pembayaranmu.';
      } else {
        hijau = true;
        tebal = 'Siap serah terima.';
        isi = ' Atur waktu ketemuan, lalu tandai selesai setelah barang diterima.';
      }
    } else if (t.status == 'selesai') {
      hijau = true;
      tebal = 'Transaksi selesai.';
      isi = ' Terima kasih sudah ikut berbagi barang!';
    } else {
      return null;
    }

    final latar = hijau ? EcoColors.soft : const Color(0xFFFFF7E6);
    final garis = hijau ? const Color(0xFFC8DCA8) : const Color(0xFFF5D9A0);
    final teks = hijau ? EcoColors.softText : const Color(0xFF6B4400);
    final ikon = hijau ? Icons.check_circle_outline_rounded : Icons.schedule_rounded;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: garis),
      ),
      child: Row(
        children: [
          Icon(ikon, size: 20, color: hijau ? EcoColors.green : const Color(0xFFB26A00)),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: tebal, style: const TextStyle(fontWeight: FontWeight.w700)),
                TextSpan(text: isi),
              ]),
              style: TextStyle(fontSize: 12, height: 1.45, color: teks),
            ),
          ),
        ],
      ),
    );
  }

  Widget _timeline(Transaksi t) {
    final p = t.pembayaran;
    final gagal = t.status == 'ditolak' || t.status == 'dibatalkan';
    final diterima = t.status == 'diterima' || t.status == 'selesai';
    final langkah = <LangkahStatus>[];

    langkah.add(LangkahStatus(
      judul: 'Diajukan',
      sub: _waktu(t.createdAt),
      keadaan: KeadaanLangkah.selesai,
    ));

    if (gagal) {
      langkah.add(LangkahStatus(
        judul: t.status == 'ditolak' ? 'Ditolak pemilik' : 'Dibatalkan pemohon',
        sub: _waktu(t.updatedAt),
        keadaan: KeadaanLangkah.gagal,
        terakhir: true,
      ));
    } else {
      langkah.add(LangkahStatus(
        judul: 'Diterima pemilik',
        sub: diterima ? 'Pemilik setuju' : 'Menunggu respons pemilik',
        keadaan: diterima ? KeadaanLangkah.selesai : KeadaanLangkah.sekarang,
      ));
      if (p.perlu) {
        final lunas = p.tahap == 'lunas';
        final sub = switch (p.tahap) {
          'lunas' => p.metode == 'cod' ? 'Bayar di tempat (COD)' : 'Lunas via ${p.metodeLabel}',
          'menunggu_konfirmasi' => 'Menunggu konfirmasi · ${p.metodeLabel}',
          _ => 'Belum dibayar',
        };
        langkah.add(LangkahStatus(
          judul: 'Pembayaran',
          sub: sub,
          keadaan: lunas
              ? KeadaanLangkah.selesai
              : (diterima ? KeadaanLangkah.sekarang : KeadaanLangkah.nanti),
        ));
      }
      final selesai = t.status == 'selesai';
      final siap = diterima && (!p.perlu || p.lunas);
      langkah.add(LangkahStatus(
        judul: 'Selesai',
        sub: selesai ? _waktu(t.updatedAt) : 'Setelah barang diserahkan',
        keadaan: selesai
            ? KeadaanLangkah.selesai
            : (siap ? KeadaanLangkah.sekarang : KeadaanLangkah.nanti),
        terakhir: true,
      ));
    }

    return _kartu(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [_judul('Status'), ...langkah],
    ));
  }

  Widget _bukti(Transaksi t) {
    final p = t.pembayaran;
    final url = p.buktiLengkap;
    return _kartu(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _judul('Bukti pembayaran'),
        if (url != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              url,
              height: 200,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 120,
                color: EcoColors.photo,
                alignment: Alignment.center,
                child: const Icon(Icons.broken_image_outlined, color: EcoColors.muted),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Text('${p.metodeLabel} · ${formatRupiah(p.total)}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: EcoColors.navy)),
        if (p.catatan.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('"${p.catatan}"',
              style: const TextStyle(
                  fontSize: 12, fontStyle: FontStyle.italic, color: EcoColors.muted)),
        ],
      ],
    ));
  }

  Widget _orang(Transaksi t) {
    final u = t.partner;
    return _kartu(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _judul(t.peran == 'pemilik' ? 'Pemohon' : 'Pemilik'),
        Row(
          children: [
            CircleAvatar(
              radius: 19,
              backgroundColor: EcoColors.navy,
              child: Text(u.nama.isNotEmpty ? u.nama[0].toUpperCase() : '?',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(u.nama,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600, color: EcoColors.navy)),
                  Text(u.domisili.isNotEmpty ? u.domisili : '@${u.username}',
                      style: const TextStyle(fontSize: 11, color: EcoColors.muted)),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: () => _salinWa(u),
              icon: const Icon(Icons.chat_outlined, size: 16),
              label: const Text('WhatsApp',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        if (t.pesan.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: EcoColors.cream,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text('"${t.pesan}"',
                style: const TextStyle(
                    fontSize: 12, fontStyle: FontStyle.italic, color: Color(0xFF374151))),
          ),
        ],
      ],
    ));
  }

  Widget? _pengambilan(Transaksi t) {
    final b = t.barang;
    if (b.metodePengambilanLabel.isEmpty) return null;
    final lokasi = b.lokasiNama.isEmpty
        ? 'Lokasi diatur lewat chat/WhatsApp'
        : (b.lokasiAlamat.isNotEmpty ? '${b.lokasiNama}, ${b.lokasiAlamat}' : b.lokasiNama);
    return _kartu(Row(
      children: [
        const Icon(Icons.location_on_outlined, color: EcoColors.green, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(b.metodePengambilanLabel,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600, color: EcoColors.navy)),
              Text(lokasi, style: const TextStyle(fontSize: 12, color: EcoColors.muted)),
            ],
          ),
        ),
      ],
    ));
  }

  Widget? _barBawah(Transaksi t) {
    if (_memproses) {
      return const SizedBox(
        height: 72,
        child: Center(child: CircularProgressIndicator(color: EcoColors.green)),
      );
    }
    final a = t.aksi;
    final tombol = <Widget>[];
    FilledButton utama(String label, VoidCallback onTap, {Color warna = EcoColors.green}) =>
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: warna,
            minimumSize: const Size.fromHeight(48),
            shape: const StadiumBorder(),
          ),
          onPressed: onTap,
          child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        );

    if (a.contains('bayar')) {
      tombol.add(Expanded(
          child: utama('Bayar Sekarang · ${formatRupiah(t.pembayaran.total)}', _bayar)));
    } else if (a.contains('konfirmasi_bayar')) {
      tombol.add(Expanded(
          child: utama('Konfirmasi Pembayaran Lunas', () => _aksi('konfirmasi_bayar'))));
    } else if (a.contains('terima')) {
      tombol.add(Expanded(
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFFC62828),
            side: const BorderSide(color: Color(0xFFE5B4B4)),
            minimumSize: const Size.fromHeight(48),
            shape: const StadiumBorder(),
          ),
          onPressed: () => _aksi('tolak'),
          child: const Text('Tolak', style: TextStyle(fontWeight: FontWeight.w600)),
        ),
      ));
      tombol.add(const SizedBox(width: 10));
      tombol.add(Expanded(child: utama('Terima', () => _aksi('terima'))));
    } else if (a.contains('selesai')) {
      tombol.add(Expanded(
          child: utama('Tandai Selesai', () => _aksi('selesai'), warna: EcoColors.navy)));
    } else if (t.status == 'selesai' && t.peran == 'pemohon') {
      tombol.add(Expanded(
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: EcoColors.green,
            minimumSize: const Size.fromHeight(48),
            shape: const StadiumBorder(),
          ),
          onPressed: () => _beriUlasan(t),
          icon: const Icon(Icons.star_outline_rounded, size: 18),
          label: const Text('Beri Ulasan',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        ),
      ));
    }

    if (tombol.isEmpty) return null;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: EcoColors.border)),
      ),
      child: SafeArea(top: false, child: Row(children: tombol)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = _t;
    Widget isi;
    if (t == null && _error == null) {
      isi = const Center(child: CircularProgressIndicator(color: EcoColors.green));
    } else if (t == null) {
      isi = Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off_rounded, size: 44, color: EcoColors.green),
            const SizedBox(height: 10),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: EcoColors.green),
              onPressed: _muat,
              child: const Text('Coba lagi'),
            ),
          ]),
        ),
      );
    } else {
      final banner = _banner(t);
      final pengambilan = _pengambilan(t);
      final adaBukti = t.pembayaran.perlu && t.pembayaran.buktiUrl.isNotEmpty;
      isi = RefreshIndicator(
        color: EcoColors.green,
        onRefresh: _muat,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            _kartuBarang(t),
            if (banner != null) ...[const SizedBox(height: 14), banner],
            const SizedBox(height: 14),
            _timeline(t),
            if (adaBukti) ...[const SizedBox(height: 14), _bukti(t)],
            const SizedBox(height: 14),
            _orang(t),
            if (pengambilan != null) ...[const SizedBox(height: 14), pengambilan],
            if (t.aksi.contains('batalkan') && !_memproses) ...[
              const SizedBox(height: 6),
              Center(
                child: TextButton(
                  onPressed: () => _aksi('batalkan'),
                  child: const Text('Batalkan pengajuan',
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFFC62828))),
                ),
              ),
            ],
          ],
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) Navigator.pop(context, _adaPerubahan);
      },
      child: Scaffold(
        backgroundColor: EcoColors.cream,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          foregroundColor: EcoColors.navy,
          title: const Text('Detail Transaksi',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, color: EcoColors.border),
          ),
        ),
        body: isi,
        bottomNavigationBar: t == null ? null : _barBawah(t),
      ),
    );
  }
}