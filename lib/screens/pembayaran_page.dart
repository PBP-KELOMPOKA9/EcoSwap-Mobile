import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/models/barang.dart';
import 'package:ecoswap_mobile/models/transaksi.dart';
import 'package:ecoswap_mobile/services/transaksi_service.dart';
import 'package:ecoswap_mobile/screens/bukti_bayar_page.dart';

// pilihan metode pembayaran, dipakai juga di halaman bukti bayar
class MetodeBayar {
  final String kode;
  final String judul;
  final String sub;
  final IconData icon;
  const MetodeBayar(this.kode, this.judul, this.sub, this.icon);

  static const daftar = [
    MetodeBayar('cod', 'Bayar di Tempat (COD)', 'Bayar tunai saat ketemuan',
        Icons.location_on_outlined),
    MetodeBayar('transfer', 'Transfer Bank', 'BCA, BNI, Mandiri',
        Icons.account_balance_outlined),
    MetodeBayar('ewallet', 'E-Wallet / QRIS', 'GoPay, OVO, DANA',
        Icons.qr_code_2_rounded),
  ];

  static MetodeBayar dari(String kode) =>
      daftar.firstWhere((m) => m.kode == kode, orElse: () => daftar.first);
}

// halaman pilih metode pembayaran (simulasi, tidak ada uang sungguhan yang berpindah)
class PembayaranPage extends StatefulWidget {
  final Transaksi transaksi;
  const PembayaranPage({super.key, required this.transaksi});

  @override
  State<PembayaranPage> createState() => _PembayaranPageState();
}

class _PembayaranPageState extends State<PembayaranPage> {
  late final TransaksiService _service;
  String _metode = 'transfer';
  bool _memproses = false;

  Transaksi get _t => widget.transaksi;
  int get _total => _t.pembayaran.total;

  // nomor tujuan dummy, dibuat dari id transaksi biar konsisten
  String get _nomorRekening =>
      'BCA 8808 ${(_t.id * 7919 % 1000000).toString().padLeft(6, '0')}';
  String get _nomorEwallet =>
      '0812 ${(_t.id * 104729 % 100000000).toString().padLeft(8, '0')}';

  @override
  void initState() {
    super.initState();
    _service = TransaksiService(context.read<CookieRequest>());
  }

  void _salin(String teks) {
    Clipboard.setData(ClipboardData(text: teks.replaceAll(RegExp(r'[^0-9]'), '')));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
          content: Text('Nomor disalin'), backgroundColor: EcoColors.navy));
  }

  Future<void> _lanjut() async {
    if (_metode != 'cod') {
      // transfer / e-wallet: lanjut upload bukti
      final terkirim = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
            builder: (_) => BuktiBayarPage(transaksi: _t, metode: _metode)),
      );
      if (terkirim == true && mounted) Navigator.pop(context, true);
      return;
    }

    setState(() => _memproses = true);
    try {
      final pesan = await _service.bayar(_t.id, 'cod');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(pesan), backgroundColor: EcoColors.green));
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.toString().replaceFirst('Exception: ', '')),
        backgroundColor: Colors.red,
      ));
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  // ===== potongan tampilan =====
  Widget _baris(String kiri, String kanan) => Row(
        children: [
          Expanded(
            child: Text(kiri,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: EcoColors.muted)),
          ),
          Text(kanan, style: const TextStyle(fontSize: 13, color: EcoColors.navy)),
        ],
      );

  Widget _ringkasan() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: EcoColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Ringkasan',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: EcoColors.navy)),
          const SizedBox(height: 10),
          _baris(_t.barang.judul, formatRupiah(_total)),
          const SizedBox(height: 8),
          _baris('Biaya layanan', 'Gratis'),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: EcoColors.border),
          ),
          Row(
            children: [
              const Text('Total',
                  style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600, color: EcoColors.navy)),
              const Spacer(),
              Text(formatRupiah(_total),
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w800, color: EcoColors.green)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _opsi(MetodeBayar m) {
    final dipilih = _metode == m.kode;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: _memproses ? null : () => setState(() => _metode = m.kode),
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: dipilih ? EcoColors.green : EcoColors.border,
              width: dipilih ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: dipilih ? EcoColors.soft : EcoColors.cream,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(m.icon, color: EcoColors.green, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.judul,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600, color: EcoColors.navy)),
                    Text(m.sub, style: const TextStyle(fontSize: 11, color: EcoColors.muted)),
                  ],
                ),
              ),
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: dipilih ? EcoColors.green : const Color(0xFFB8BFAE),
                    width: 2,
                  ),
                ),
                alignment: Alignment.center,
                child: dipilih
                    ? Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                            color: EcoColors.green, shape: BoxShape.circle),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoTujuan() {
    Widget kotak(List<Widget> isi) => Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: EcoColors.sage,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: isi),
        );

    Widget nomor(String label, String isi, String atasNama) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF3E4757))),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(isi,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700, color: EcoColors.navy)),
                      Text(atasNama,
                          style: const TextStyle(fontSize: 12, color: Color(0xFF3E4757))),
                    ],
                  ),
                ),
                Material(
                  color: Colors.white,
                  shape: const StadiumBorder(),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => _salin(isi),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.copy_rounded, size: 14, color: EcoColors.green),
                          SizedBox(width: 6),
                          Text('Salin',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: EcoColors.green)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );

    switch (_metode) {
      case 'transfer':
        return kotak([
          nomor('Transfer ke rekening penampung EcoSwap', _nomorRekening, 'a.n. EcoSwap Kampus'),
          const SizedBox(height: 10),
          const Text('Setelah transfer, unggah foto bukti di langkah berikutnya.',
              style: TextStyle(fontSize: 12, color: Color(0xFF3E4757))),
        ]);
      case 'ewallet':
        return kotak([
          nomor('Kirim ke nomor e-wallet EcoSwap', _nomorEwallet, 'a.n. EcoSwap Kampus'),
          const SizedBox(height: 10),
          const Text('Setelah bayar, unggah screenshot bukti di langkah berikutnya.',
              style: TextStyle(fontSize: 12, color: Color(0xFF3E4757))),
        ]);
      default:
        return kotak([
          Text(
            'Siapkan uang pas ${formatRupiah(_total)} dan bayar langsung ke '
            '${_t.pemilik.nama} saat serah terima barang.',
            style: const TextStyle(fontSize: 13, height: 1.45, color: EcoColors.navy),
          ),
        ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EcoColors.cream,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: EcoColors.navy,
        title: const Text('Pembayaran',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: EcoColors.border),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          _ringkasan(),
          const Padding(
            padding: EdgeInsets.only(top: 18, bottom: 10),
            child: Text('Pilih metode pembayaran',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w800, color: EcoColors.navy)),
          ),
          for (final m in MetodeBayar.daftar) _opsi(m),
          const SizedBox(height: 2),
          _infoTujuan(),
          const SizedBox(height: 14),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lock_outline_rounded, size: 14, color: EcoColors.muted),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Pembayaran simulasi untuk keperluan tugas, tidak ada uang sungguhan yang dipotong.',
                  style: TextStyle(fontSize: 11, color: EcoColors.muted, height: 1.4),
                ),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: EcoColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: EcoColors.green,
              minimumSize: const Size.fromHeight(48),
              shape: const StadiumBorder(),
            ),
            onPressed: _memproses ? null : _lanjut,
            child: _memproses
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                  )
                : Text(
                    _metode == 'cod' ? 'Konfirmasi Bayar di Tempat' : 'Saya Sudah Bayar',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
          ),
        ),
      ),
    );
  }
}