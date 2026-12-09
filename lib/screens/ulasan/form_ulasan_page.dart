import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/models/ulasan.dart';
import 'package:ecoswap_mobile/services/ulasan_service.dart';

const int _maksFotoUlasan = 5;

class _FotoUlasanBaru {
  final XFile file;
  final Uint8List bytes;
  _FotoUlasanBaru(this.file, this.bytes);
}

class FormUlasanPage extends StatefulWidget {
  final int? barangId;
  final String? barangJudul;
  final Ulasan? ulasan;

  const FormUlasanPage({
    super.key,
    this.barangId,
    this.barangJudul,
    this.ulasan,
  });

  bool get isEdit => ulasan != null;

  @override
  State<FormUlasanPage> createState() => _FormUlasanPageState();
}

class _FormUlasanPageState extends State<FormUlasanPage> {
  final _formKey = GlobalKey<FormState>();
  final _komentarController = TextEditingController();
  final _picker = ImagePicker();
  late final UlasanService _service;

  int _rating = 5;
  List<FotoUlasan> _fotoLama = [];
  final Set<int> _hapusFotoIds = {};
  final List<_FotoUlasanBaru> _fotoBaru = [];
  bool _menyimpan = false;

  static const _labelRating = {
    1: 'Sangat Kurang',
    2: 'Kurang Memuaskan',
    3: 'Cukup Baik',
    4: 'Bagus',
    5: 'Sangat Bagus!',
  };

  @override
  void initState() {
    super.initState();
    _service = UlasanService(context.read<CookieRequest>());
    final u = widget.ulasan;
    if (u != null) {
      _rating = u.rating.clamp(1, 5);
      _komentarController.text = u.komentar;
      _fotoLama = List.of(u.fotoTerlampir);
    }
  }

  @override
  void dispose() {
    _komentarController.dispose();
    super.dispose();
  }

  int get _jumlahFoto =>
      _fotoLama.where((f) => !_hapusFotoIds.contains(f.id)).length +
      _fotoBaru.length;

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

  Future<void> _pilihFoto() async {
    if (_jumlahFoto >= _maksFotoUlasan) {
      _snack('Maksimal $_maksFotoUlasan foto per ulasan', error: true);
      return;
    }

    final sumber = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: EcoColors.green,
              ),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_camera_outlined,
                color: EcoColors.green,
              ),
              title: const Text('Ambil dengan kamera'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (sumber == null) return;

    try {
      List<XFile> hasil;
      if (sumber == ImageSource.gallery) {
        hasil = await _picker.pickMultiImage(imageQuality: 80, maxWidth: 1600);
      } else {
        final x = await _picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 80,
          maxWidth: 1600,
        );
        hasil = x == null ? [] : [x];
      }
      if (hasil.isEmpty) return;

      final sisa = _maksFotoUlasan - _jumlahFoto;
      if (hasil.length > sisa) {
        _snack('Maksimal $sisa foto lagi yang bisa ditambahkan', error: true);
        hasil = hasil.take(sisa).toList();
      }
      for (final x in hasil) {
        final bytes = await x.readAsBytes();
        _fotoBaru.add(_FotoUlasanBaru(x, bytes));
      }
      if (mounted) setState(() {});
    } catch (e) {
      _snack('Gagal mengambil foto: $e', error: true);
    }
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _menyimpan = true);

    try {
      await _service.simpanUlasan(
        ulasanId: widget.ulasan?.id,
        barangId: widget.barangId ?? widget.ulasan?.barangId,
        rating: _rating,
        komentar: _komentarController.text.trim(),
        fotoBaru: _fotoBaru.map((f) => f.file).toList(),
        deletedImageIds: _hapusFotoIds.toList(),
      );
      if (!mounted) return;
      _snack(
        widget.isEdit
            ? 'Ulasan berhasil diperbarui!'
            : 'Terima kasih, ulasan berhasil dikirim!',
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      _snack(e.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  Widget _kotakFoto({required Widget child, required VoidCallback onHapus}) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(width: 80, height: 80, child: child),
        ),
        Positioned(
          top: 2,
          right: 2,
          child: InkWell(
            onTap: onHapus,
            customBorder: const CircleBorder(),
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, size: 14, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final judulBarang = widget.barangJudul ?? widget.ulasan?.barangJudul ?? '';
    final fotoLamaTampil = _fotoLama
        .where((f) => !_hapusFotoIds.contains(f.id))
        .toList();

    return Scaffold(
      backgroundColor: EcoColors.cream,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: EcoColors.navy,
        title: Text(
          widget.isEdit ? 'Edit Ulasan' : 'Tulis Ulasan',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            if (judulBarang.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: EcoColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.inventory_2_outlined,
                      color: EcoColors.green,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Barang yang diulas',
                            style: TextStyle(
                              fontSize: 11,
                              color: EcoColors.muted,
                            ),
                          ),
                          Text(
                            judulBarang,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: EcoColors.navy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            // Pemilih bintang interaktif
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: EcoColors.border),
              ),
              child: Column(
                children: [
                  const Text(
                    'Bagaimana pengalamanmu?',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: EcoColors.navy,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (i) {
                      final bintang = i + 1;
                      return IconButton(
                        iconSize: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        onPressed: () => setState(() => _rating = bintang),
                        icon: Icon(
                          bintang <= _rating
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: const Color(0xFFF59E0B),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _labelRating[_rating] ?? '',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: EcoColors.green,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),
            const Text(
              'Komentar (opsional)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: EcoColors.navy,
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _komentarController,
              maxLines: 4,
              maxLength: 500,
              decoration: InputDecoration(
                hintText: 'Ceritakan kondisi barang, keramahan pemilik, atau proses pengambilan...',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: EcoColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: EcoColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: EcoColors.green,
                    width: 1.5,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),
            Text(
              'Foto ulasan ($_jumlahFoto/$_maksFotoUlasan) · opsional',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: EcoColors.navy,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in fotoLamaTampil)
                  _kotakFoto(
                    child: Image.network(
                      f.fullUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          Container(color: EcoColors.photo),
                    ),
                    onHapus: () => setState(() => _hapusFotoIds.add(f.id)),
                  ),
                for (final f in _fotoBaru)
                  _kotakFoto(
                    child: Image.memory(f.bytes, fit: BoxFit.cover),
                    onHapus: () => setState(() => _fotoBaru.remove(f)),
                  ),
                if (_jumlahFoto < _maksFotoUlasan)
                  InkWell(
                    onTap: _pilihFoto,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFB9C79A),
                          width: 1.5,
                        ),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_a_photo_outlined,
                            color: EcoColors.green,
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Tambah',
                            style: TextStyle(
                              fontSize: 11,
                              color: EcoColors.green,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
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
            onPressed: _menyimpan ? null : _simpan,
            child: _menyimpan
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    widget.isEdit ? 'Simpan Perubahan' : 'Kirim Ulasan',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
