import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/models/barang.dart';
import 'package:ecoswap_mobile/services/barang_service.dart';

const int maksFoto = 5;

// foto yang baru dipilih dari galeri/kamera, disimpan bytes-nya buat preview
class _FotoBaru {
  final XFile file;
  final Uint8List bytes;
  _FotoBaru(this.file, this.bytes);
}

// form tambah barang (barang == null) dan edit barang (barang diisi)
class FormBarangPage extends StatefulWidget {
  final Barang? barang;
  const FormBarangPage({super.key, this.barang});

  bool get isEdit => barang != null;

  @override
  State<FormBarangPage> createState() => _FormBarangPageState();
}

class _FormBarangPageState extends State<FormBarangPage> {
  final _formKey = GlobalKey<FormState>();
  final _judulController = TextEditingController();
  final _deskripsiController = TextEditingController();
  final _hargaController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  late BarangService _service;

  String? _kategori;
  String? _kondisi;
  String _tipe = 'jual';
  String _metode = 'cod';

  List<FotoBarang> _fotoLama = []; // foto yang sudah ada di server (mode edit)
  final Set<int> _hapusFotoIds = {}; // foto lama yang ditandai untuk dihapus
  final List<_FotoBaru> _fotoBaru = [];
  String? _errorFoto;
  bool _menyimpan = false;

  @override
  void initState() {
    super.initState();
    _service = BarangService(context.read<CookieRequest>());
    final b = widget.barang;
    if (b != null) {
      _judulController.text = b.judul;
      _deskripsiController.text = b.deskripsi;
      _hargaController.text = b.harga > 0 ? b.harga.toString() : '';
      _kategori = b.kategori;
      _kondisi = b.kondisi;
      _tipe = b.tipe;
      _metode = b.metodePengambilan.isEmpty ? 'cod' : b.metodePengambilan;
      _fotoLama = List.of(b.foto);
    }
  }

  @override
  void dispose() {
    _judulController.dispose();
    _deskripsiController.dispose();
    _hargaController.dispose();
    super.dispose();
  }

  int get _jumlahFoto =>
      _fotoLama.where((f) => !_hapusFotoIds.contains(f.id)).length +
      _fotoBaru.length;

  // ===== ambil foto =====
  Future<void> _pilihSumberFoto() async {
    if (_jumlahFoto >= maksFoto) {
      _snack('Maksimal $maksFoto foto per barang', error: true);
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
              leading: const Icon(Icons.photo_library_outlined, color: EcoColors.green),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined, color: EcoColors.green),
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

      final sisaSlot = maksFoto - _jumlahFoto;
      if (hasil.length > sisaSlot) {
        _snack('Cuma $sisaSlot foto lagi yang bisa ditambahkan', error: true);
        hasil = hasil.take(sisaSlot).toList();
      }
      for (final x in hasil) {
        final bytes = await x.readAsBytes();
        if (bytes.length > 5 * 1024 * 1024) {
          _snack('"${x.name}" lebih dari 5 MB, dilewati', error: true);
          continue;
        }
        _fotoBaru.add(_FotoBaru(x, bytes));
      }
      setState(() => _errorFoto = null);
    } catch (e) {
      _snack('Gagal mengambil foto: $e', error: true);
    }
  }

  // ===== simpan =====
  Future<void> _simpan() async {
    final formValid = _formKey.currentState!.validate();
    final fotoValid = _jumlahFoto > 0;
    setState(() => _errorFoto = fotoValid ? null : 'Unggah minimal 1 foto barang');
    if (!formValid || !fotoValid) return;

    setState(() => _menyimpan = true);
    try {
      final hasil = await _service.simpanBarang(
        id: widget.barang?.id,
        data: {
          'judul': _judulController.text.trim(),
          'deskripsi': _deskripsiController.text.trim(),
          'kategori': _kategori!,
          'kondisi': _kondisi!,
          'tipe': _tipe,
          'harga': _tipe == 'jual' ? _hargaController.text.trim() : '0',
          'metode_pengambilan': _metode,
        },
        fotoBaru: _fotoBaru.map((f) => f.file).toList(),
        hapusFotoIds: _hapusFotoIds.toList(),
      );
      if (!mounted) return;
      _snack(widget.isEdit
          ? 'Perubahan "${hasil.judul}" disimpan'
          : '"${hasil.judul}" berhasil dipasang!');
      Navigator.pop(context, true);
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  void _snack(String pesan, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(pesan),
        backgroundColor: error ? Colors.red : null,
      ));
  }

  // ===== potongan tampilan =====
  InputDecoration _dekorasi(String hint, {String? prefix}) => InputDecoration(
        hintText: hint,
        prefixText: prefix,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
          borderSide: const BorderSide(color: EcoColors.green, width: 1.5),
        ),
      );

  Widget _label(String teks) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 14),
        child: Text(teks,
            style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: EcoColors.navy)),
      );

  Widget _kotakFoto({required Widget child, VoidCallback? onHapus}) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(width: 80, height: 80, child: child),
        ),
        if (onHapus != null)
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

  Widget _bagianFoto() {
    final fotoLamaTampil =
        _fotoLama.where((f) => !_hapusFotoIds.contains(f.id)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Foto barang ($_jumlahFoto/$maksFoto)'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final f in fotoLamaTampil)
              _kotakFoto(
                child: Image.network(
                  f.fullUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (c, e, s) => Container(color: EcoColors.photo),
                ),
                onHapus: () => setState(() => _hapusFotoIds.add(f.id)),
              ),
            for (final f in _fotoBaru)
              _kotakFoto(
                child: Image.memory(f.bytes, fit: BoxFit.cover),
                onHapus: () => setState(() => _fotoBaru.remove(f)),
              ),
            if (_jumlahFoto < maksFoto)
              InkWell(
                onTap: _pilihSumberFoto,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _errorFoto != null ? Colors.red : const Color(0xFFB9C79A),
                      width: 1.5,
                    ),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_a_photo_outlined, color: EcoColors.green),
                      SizedBox(height: 4),
                      Text('Tambah',
                          style: TextStyle(fontSize: 11, color: EcoColors.green)),
                    ],
                  ),
                ),
              ),
          ],
        ),
        if (_errorFoto != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(_errorFoto!,
                style: const TextStyle(fontSize: 12, color: Colors.red)),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EcoColors.cream,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: EcoColors.navy,
        title: Text(widget.isEdit ? 'Edit Barang' : 'Tambah Barang',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
          children: [
            _bagianFoto(),

            _label('Judul barang'),
            TextFormField(
              controller: _judulController,
              maxLength: 100,
              decoration: _dekorasi('Contoh: Rak buku kayu 4 susun'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Judul wajib diisi' : null,
            ),

            _label('Deskripsi'),
            TextFormField(
              controller: _deskripsiController,
              maxLines: 4,
              maxLength: 500,
              decoration: _dekorasi('Ceritakan kondisi, ukuran, dan detail penting lainnya'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Deskripsi wajib diisi' : null,
            ),

            _label('Kategori'),
            DropdownButtonFormField<String>(
              initialValue: _kategori,
              decoration: _dekorasi('Pilih kategori'),
              items: [
                for (final k in pilihanKategori)
                  DropdownMenuItem(value: k.key, child: Text(k.value)),
              ],
              onChanged: (v) => setState(() => _kategori = v),
              validator: (v) => v == null ? 'Pilih kategori barang' : null,
            ),

            _label('Kondisi'),
            DropdownButtonFormField<String>(
              initialValue: _kondisi,
              decoration: _dekorasi('Pilih kondisi'),
              items: [
                for (final k in pilihanKondisi)
                  DropdownMenuItem(value: k.key, child: Text(k.value)),
              ],
              onChanged: (v) => setState(() => _kondisi = v),
              validator: (v) => v == null ? 'Pilih kondisi barang' : null,
            ),

            _label('Tipe transaksi'),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                    value: 'donasi',
                    label: Text('Donasi'),
                    icon: Icon(Icons.volunteer_activism_outlined)),
                ButtonSegment(
                    value: 'jual',
                    label: Text('Jual'),
                    icon: Icon(Icons.sell_outlined)),
              ],
              selected: {_tipe},
              onSelectionChanged: (s) => setState(() => _tipe = s.first),
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: EcoColors.navy,
                selectedForegroundColor: Colors.white,
                backgroundColor: Colors.white,
              ),
            ),

            if (_tipe == 'jual') ...[
              _label('Harga'),
              TextFormField(
                controller: _hargaController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: _dekorasi('Contoh: 25000', prefix: 'Rp '),
                validator: (v) {
                  final angka = int.tryParse(v ?? '') ?? 0;
                  return angka <= 0 ? 'Harga wajib diisi untuk barang yang dijual' : null;
                },
              ),
            ],

            _label('Metode pengambilan'),
            DropdownButtonFormField<String>(
              initialValue: _metode,
              decoration: _dekorasi('Pilih metode'),
              items: const [
                DropdownMenuItem(value: 'cod', child: Text('Ketemuan Langsung (COD)')),
                DropdownMenuItem(value: 'kurir', child: Text('Kirim via Kurir')),
                DropdownMenuItem(value: 'keduanya', child: Text('COD & Kirim Kurir')),
              ],
              onChanged: (v) => setState(() => _metode = v ?? 'cod'),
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
                        strokeWidth: 2.5, color: Colors.white),
                  )
                : Text(widget.isEdit ? 'Simpan Perubahan' : 'Pasang Barang'),
          ),
        ),
      ),
    );
  }
}