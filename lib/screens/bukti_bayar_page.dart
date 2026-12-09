import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/models/barang.dart';
import 'package:ecoswap_mobile/models/transaksi.dart';
import 'package:ecoswap_mobile/services/transaksi_service.dart';
import 'package:ecoswap_mobile/screens/pembayaran_page.dart';
import 'package:ecoswap_mobile/widgets/transaksi/status_timeline.dart';

// upload foto bukti transfer / e-wallet, lalu menunggu pemilik mengecek
class BuktiBayarPage extends StatefulWidget {
  final Transaksi transaksi;
  final String metode;
  const BuktiBayarPage({super.key, required this.transaksi, required this.metode});

  @override
  State<BuktiBayarPage> createState() => _BuktiBayarPageState();
}

class _BuktiBayarPageState extends State<BuktiBayarPage> {
  late final TransaksiService _service;
  final _catatan = TextEditingController();
  XFile? _foto;
  Uint8List? _preview;
  bool _mengirim = false;

  @override
  void initState() {
    super.initState();
    _service = TransaksiService(context.read<CookieRequest>());
  }

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _pilihFoto() async {
    final foto = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (foto == null) return;
    final bytes = await foto.readAsBytes();
    if (bytes.length > 5 * 1024 * 1024) {
      _snack('Ukuran foto maksimal 5 MB', error: true);
      return;
    }
    setState(() {
      _foto = foto;
      _preview = bytes;
    });
  }

  Future<void> _kirim() async {
    if (_foto == null) return;
    setState(() => _mengirim = true);
    try {
      final pesan = await _service.bayar(
        widget.transaksi.id,
        widget.metode,
        bukti: _foto,
        catatan: _catatan.text.trim(),
      );
      if (!mounted) return;
      _snack(pesan);
      Navigator.pop(context, true);
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  void _snack(String teks, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(teks),
        backgroundColor: error ? Colors.red : EcoColors.green,
      ));
  }

  Widget _kotakUnggah() {
    return InkWell(
      onTap: _mengirim ? null : _pilihFoto,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 200,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFB9C79A), width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: _preview != null
            ? Stack(
                fit: StackFit.expand,
                children: [
                  Image.memory(_preview!, fit: BoxFit.cover),
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.refresh_rounded, size: 14, color: EcoColors.green),
                          SizedBox(width: 4),
                          Text('Ganti foto',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: EcoColors.green)),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: const BoxDecoration(
                        color: EcoColors.sage, shape: BoxShape.circle),
                    child: const Icon(Icons.upload_rounded, color: EcoColors.green),
                  ),
                  const SizedBox(height: 8),
                  const Text('Unggah foto bukti pembayaran',
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w500, color: EcoColors.navy)),
                  const SizedBox(height: 2),
                  const Text('JPG atau PNG, maks. 5 MB',
                      style: TextStyle(fontSize: 11, color: EcoColors.muted)),
                ],
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.transaksi;
    final metode = MetodeBayar.dari(widget.metode);
    return Scaffold(
      backgroundColor: EcoColors.cream,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: EcoColors.navy,
        title: const Text('Upload Bukti Pembayaran',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: EcoColors.border),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: EcoColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(metode.judul,
                          style: const TextStyle(fontSize: 11, color: EcoColors.muted)),
                      Text(t.barang.judul,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600, color: EcoColors.navy)),
                    ],
                  ),
                ),
                Text(formatRupiah(t.pembayaran.total),
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800, color: EcoColors.green)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _kotakUnggah(),
          const SizedBox(height: 14),
          const Text('Catatan untuk pemilik (opsional)',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: EcoColors.navy)),
          const SizedBox(height: 6),
          TextField(
            controller: _catatan,
            maxLines: 3,
            maxLength: 300,
            decoration: InputDecoration(
              hintText: 'Contoh: Sudah transfer ya kak, nanti ketemuan jam 4 sore.',
              hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.all(14),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: EcoColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: EcoColors.green, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: EcoColors.border),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Setelah kamu kirim',
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w800, color: EcoColors.navy)),
                SizedBox(height: 12),
                LangkahStatus(
                  judul: 'Menunggu konfirmasi',
                  sub: 'Pemilik mengecek bukti pembayaran',
                  keadaan: KeadaanLangkah.sekarang,
                ),
                LangkahStatus(
                  judul: 'Lunas',
                  sub: 'Lalu atur pengambilan barang dengan pemilik',
                  keadaan: KeadaanLangkah.nanti,
                  terakhir: true,
                ),
              ],
            ),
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
            onPressed: (_foto == null || _mengirim) ? null : _kirim,
            child: _mengirim
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                  )
                : const Text('Kirim Bukti',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          ),
        ),
      ),
    );
  }
}