import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/models/barang.dart';
import 'package:ecoswap_mobile/models/transaksi.dart';
import 'package:ecoswap_mobile/services/transaksi_service.dart';
import 'package:ecoswap_mobile/widgets/barang/barang_card.dart';

// halaman pembayaran simulasi untuk barang jual (tidak ada uang sungguhan yang berpindah)
class PembayaranPage extends StatefulWidget {
  final Transaksi transaksi;
  const PembayaranPage({super.key, required this.transaksi});

  @override
  State<PembayaranPage> createState() => _PembayaranPageState();
}

class _MetodeBayar {
  final String kode;
  final String judul;
  final String sub;
  final IconData icon;
  const _MetodeBayar(this.kode, this.judul, this.sub, this.icon);
}

class _PembayaranPageState extends State<PembayaranPage> {
  static const _daftarMetode = [
    _MetodeBayar('cod', 'Bayar di Tempat (COD)', 'Bayar tunai saat ketemu pemilik',
        Icons.handshake_outlined),
    _MetodeBayar('transfer', 'Transfer Bank', 'Virtual account EcoSwap',
        Icons.account_balance_outlined),
    _MetodeBayar('ewallet', 'E-Wallet', 'GoPay, OVO, DANA, ShopeePay',
        Icons.account_balance_wallet_outlined),
  ];

  late final TransaksiService _service;
  String? _metode;
  bool _memproses = false;
  bool _berhasil = false;
  String _pesanServer = '';

  Transaksi get _t => widget.transaksi;
  int get _biayaLayanan => 0; // gratis, ditampilkan biar rincian terasa lengkap
  int get _total => _t.pembayaran.total + _biayaLayanan;

  // nomor tujuan dummy, dibuat dari id transaksi biar konsisten
  String get _nomorVa => '8808 ${(_t.id * 7919 % 100000000).toString().padLeft(8, '0')}';
  String get _nomorEwallet => '0812 ${(_t.id * 104729 % 100000000).toString().padLeft(8, '0')}';

  @override
  void initState() {
    super.initState();
    _service = TransaksiService(context.read<CookieRequest>());
  }

  Future<void> _konfirmasi() async {
    if (_metode == null) return;
    setState(() => _memproses = true);
    try {
      // jeda sebentar biar terasa seperti memproses pembayaran
      await Future.delayed(const Duration(milliseconds: 900));
      final pesan = await _service.bayar(_t.id, _metode!);
      if (!mounted) return;
      setState(() {
        _berhasil = true;
        _pesanServer = pesan;
      });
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

  void _salin(String teks, String label) {
    Clipboard.setData(ClipboardData(text: teks.replaceAll(' ', '')));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$label disalin'), backgroundColor: EcoColors.navy));
  }

  // ===== potongan tampilan =====
  Widget _kartu({required Widget child, EdgeInsets padding = const EdgeInsets.all(16)}) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: EcoColors.border),
      ),
      child: child,
    );
  }

  Widget _judul(String teks) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
        child: Text(teks,
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w800, color: EcoColors.navy)),
      );

  Widget _barisRincian(String label, String nilai, {bool tebal = false}) {
    final gaya = TextStyle(
      fontSize: tebal ? 16 : 13,
      fontWeight: tebal ? FontWeight.w800 : FontWeight.w500,
      color: tebal ? EcoColors.navy : EcoColors.muted,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(label, style: gaya),
          const Spacer(),
          Text(nilai, style: gaya.copyWith(color: tebal ? EcoColors.green : EcoColors.navy)),
        ],
      ),
    );
  }

  Widget _pilihanMetode(_MetodeBayar m) {
    final dipilih = _metode == m.kode;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: _memproses ? null : () => setState(() => _metode = m.kode),
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: dipilih ? EcoColors.soft : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: dipilih ? EcoColors.green : EcoColors.border,
              width: dipilih ? 1.8 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: dipilih ? Colors.white : EcoColors.cream,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(m.icon, color: EcoColors.green, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.judul,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, color: EcoColors.navy, fontSize: 14)),
                    const SizedBox(height: 2),
                    Text(m.sub, style: const TextStyle(fontSize: 12, color: EcoColors.muted)),
                  ],
                ),
              ),
              Icon(
                dipilih ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                color: dipilih ? EcoColors.green : EcoColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _instruksi() {
    if (_metode == null) return const SizedBox.shrink();

    Widget nomor(String label, String isi) => Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
          decoration: BoxDecoration(
            color: EcoColors.cream,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: const TextStyle(fontSize: 11, color: EcoColors.muted)),
                    const SizedBox(height: 2),
                    Text(isi,
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                            color: EcoColors.navy)),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => _salin(isi, label),
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: const Text('Salin'),
              ),
            ],
          ),
        );

    final List<Widget> isi;
    switch (_metode) {
      case 'transfer':
        isi = [
          const Text('Transfer ke virtual account berikut dari m-banking mana pun.',
              style: TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF374151))),
          nomor('Nomor Virtual Account', _nomorVa),
        ];
        break;
      case 'ewallet':
        isi = [
          const Text('Kirim ke nomor e-wallet EcoSwap berikut, lalu tekan konfirmasi.',
              style: TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF374151))),
          nomor('Nomor E-Wallet', _nomorEwallet),
        ];
        break;
      default:
        isi = [
          Text(
            'Siapkan uang pas ${formatRupiah(_total)} dan bayar langsung ke '
            '${_t.pemilik.nama} saat serah terima barang.',
            style: const TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF374151)),
          ),
        ];
    }

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: _kartu(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 18, color: EcoColors.green),
                SizedBox(width: 6),
                Text('Cara bayar',
                    style: TextStyle(fontWeight: FontWeight.w800, color: EcoColors.navy)),
              ],
            ),
            const SizedBox(height: 8),
            ...isi,
          ],
        ),
      ),
    );
  }

  Widget _formBayar() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _judul('Barang'),
        _kartu(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 64,
                child: FotoBarangBox(
                  url: _t.barang.fotoLengkap,
                  height: 64,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_t.barang.judul,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w800, color: EcoColors.navy)),
                    const SizedBox(height: 4),
                    Text('Penjual: ${_t.pemilik.nama}',
                        style: const TextStyle(fontSize: 12, color: EcoColors.muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
        _judul('Metode Pembayaran'),
        for (final m in _daftarMetode) _pilihanMetode(m),
        _instruksi(),
        _judul('Rincian'),
        _kartu(
          child: Column(
            children: [
              _barisRincian('Harga barang', formatRupiah(_t.pembayaran.total)),
              _barisRincian('Biaya layanan', 'Gratis'),
              const Divider(height: 20, color: EcoColors.border),
              _barisRincian('Total bayar', formatRupiah(_total), tebal: true),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lock_outline_rounded, size: 14, color: EcoColors.muted),
            SizedBox(width: 6),
            Expanded(
              child: Text(
                'Ini pembayaran simulasi untuk keperluan tugas, tidak ada uang sungguhan yang dipotong.',
                style: TextStyle(fontSize: 11, color: EcoColors.muted, height: 1.4),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _layarBerhasil() {
    final label = _daftarMetode.firstWhere((m) => m.kode == _metode).judul;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: const BoxDecoration(color: EcoColors.soft, shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded, size: 56, color: EcoColors.green),
            ),
            const SizedBox(height: 18),
            Text(
              _metode == 'cod' ? 'Siap bayar di tempat!' : 'Pembayaran berhasil!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w900, color: EcoColors.navy),
            ),
            const SizedBox(height: 6),
            Text(_pesanServer,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: EcoColors.muted)),
            const SizedBox(height: 20),
            _kartu(
              child: Column(
                children: [
                  _barisRincian('Barang', _t.barang.judul),
                  _barisRincian('Metode', label),
                  _barisRincian('Total', formatRupiah(_total), tebal: true),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Langkah berikutnya: ketemu ${_t.pemilik.nama} untuk serah terima, '
              'lalu tekan "Selesai" di halaman Transaksi.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: EcoColors.muted, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_memproses && !_berhasil,
      onPopInvokedWithResult: (didPop, result) {
        // tombol back hp setelah bayar tetap ngasih tahu halaman transaksi buat refresh
        if (!didPop && _berhasil) Navigator.pop(context, true);
      },
      child: Scaffold(
        backgroundColor: EcoColors.cream,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          foregroundColor: EcoColors.navy,
          automaticallyImplyLeading: !_berhasil,
          title: const Text('Pembayaran',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        ),
        body: _berhasil ? _layarBerhasil() : _formBayar(),
        bottomNavigationBar: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: EcoColors.border)),
          ),
          child: SafeArea(
            top: false,
            child: _berhasil
                ? FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: EcoColors.green,
                      minimumSize: const Size.fromHeight(52),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Kembali ke Transaksi',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                  )
                : Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Total',
                                style: TextStyle(fontSize: 12, color: EcoColors.muted)),
                            Text(formatRupiah(_total),
                                style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: EcoColors.navy)),
                          ],
                        ),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: EcoColors.green,
                          minimumSize: const Size(170, 52),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: (_metode == null || _memproses) ? null : _konfirmasi,
                        child: _memproses
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.5, color: Colors.white),
                              )
                            : Text(_metode == 'cod' ? 'Konfirmasi COD' : 'Bayar Sekarang',
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}