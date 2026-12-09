import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/models/barang.dart';
import 'package:ecoswap_mobile/screens/barang/lokasi_picker_page.dart';
import 'package:ecoswap_mobile/services/barang_service.dart';
import 'package:ecoswap_mobile/services/lokasi_service.dart';

const int maksFoto = 5;

String _formatHargaRupiah(String value) {
  final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return '';

  final hasil = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) hasil.write('.');
    hasil.write(digits[i]);
  }
  return hasil.toString();
}

class RibuanInputFormatter extends TextInputFormatter {
  const RibuanInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!newValue.composing.isCollapsed) return newValue;

    final digitsBeforeCursor = newValue.text
        .substring(
          0,
          newValue.selection.extentOffset.clamp(0, newValue.text.length),
        )
        .replaceAll(RegExp(r'[^0-9]'), '')
        .length;
    final formatted = _formatHargaRupiah(newValue.text);

    var cursorOffset = 0;
    var digitCount = 0;
    for (var i = 0; i < formatted.length; i++) {
      if (formatted.codeUnitAt(i) >= 48 && formatted.codeUnitAt(i) <= 57) {
        digitCount++;
        if (digitCount == digitsBeforeCursor) {
          cursorOffset = i + 1;
          break;
        }
      }
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursorOffset),
    );
  }
}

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

  // metode pengambilan barang (checkbox)
  bool _codSelected = true;
  bool _kurirSelected = false;

  // Lokasi terpilih untuk pertemuan langsung.
  LokasiPilihan? _lokasiTerpilih;

  List<FotoBarang> _fotoLama = []; // foto yang sudah ada di server (mode edit)
  final Set<int> _hapusFotoIds = {}; // foto lama yang ditandai untuk dihapus
  final List<_FotoBaru> _fotoBaru = [];
  String? _errorFoto;
  String? _errorLokasi;
  bool _menyimpan = false;

  @override
  void initState() {
    super.initState();
    _service = BarangService(context.read<CookieRequest>());
    final b = widget.barang;
    if (b != null) {
      _judulController.text = b.judul;
      _deskripsiController.text = b.deskripsi;
      _hargaController.text = _formatHargaRupiah(
        b.harga > 0 ? b.harga.toString() : '',
      );
      _kategori = b.kategori;
      _kondisi = b.kondisi;
      _tipe = b.tipe;

      final m = b.metodePengambilan;
      _codSelected = m == 'cod' || m == 'keduanya' || m.isEmpty;
      _kurirSelected = m == 'kurir' || m == 'keduanya';

      if (b.lokasi != null) {
        _lokasiTerpilih = LokasiPilihan(
          nama: b.lokasi!.namaTempat,
          alamat: b.lokasi!.alamatLengkap.isNotEmpty
              ? b.lokasi!.alamatLengkap
              : b.lokasi!.namaTempat,
          latitude: b.lokasi!.latitude,
          longitude: b.lokasi!.longitude,
        );
      }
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

  Future<void> _pilihLokasi() async {
    final lokasi = await Navigator.push<LokasiPilihan>(
      context,
      MaterialPageRoute(
        builder: (context) => LokasiPickerPage(lokasiAwal: _lokasiTerpilih),
      ),
    );
    if (lokasi == null || !mounted) return;
    setState(() {
      _lokasiTerpilih = lokasi;
      _errorLokasi = null;
    });
  }

  int get _jumlahFoto =>
      _fotoLama.where((f) => !_hapusFotoIds.contains(f.id)).length +
      _fotoBaru.length;

  String get _metodeComputed {
    if (_codSelected && _kurirSelected) return 'keduanya';
    if (_codSelected) return 'cod';
    if (_kurirSelected) return 'kurir';
    return '';
  }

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
    final metodeValid = _codSelected || _kurirSelected;
    final lokasiValid = !_codSelected || _lokasiTerpilih != null;

    setState(
      () => _errorFoto = fotoValid ? null : 'Unggah minimal 1 foto barang',
    );

    if (!formValid || !fotoValid) {
      _snack('Lengkapi semua data barang sebelum menyimpan', error: true);
      return;
    }

    if (!metodeValid) {
      _snack('Pilih setidaknya satu metode pengambilan barang', error: true);
      return;
    }

    if (!lokasiValid) {
      setState(
        () => _errorLokasi = 'Pilih lokasi temu di peta untuk metode COD',
      );
      _snack('Pilih lokasi temu di peta untuk metode COD', error: true);
      return;
    }

    setState(() => _menyimpan = true);
    try {
      final dataLokasi = _lokasiTerpilih?.nama ?? '';
      final hasil = await _service.simpanBarang(
        id: widget.barang?.id,
        data: {
          'judul': _judulController.text.trim(),
          'deskripsi': _deskripsiController.text.trim(),
          'kategori': _kategori!,
          'kondisi': _kondisi!,
          'tipe': _tipe,
          'harga': _tipe == 'jual'
              ? _hargaController.text.replaceAll('.', '')
              : '0',
          'metode_pengambilan': _metodeComputed,
          if (dataLokasi.isNotEmpty) 'nama_tempat': dataLokasi,
          if (dataLokasi.isNotEmpty) 'lokasi_nama': dataLokasi,
          if (_lokasiTerpilih != null)
            'alamat_lengkap': _lokasiTerpilih!.alamat,
          if (_lokasiTerpilih != null)
            'latitude': _lokasiTerpilih!.latitude.toString(),
          if (_lokasiTerpilih != null)
            'longitude': _lokasiTerpilih!.longitude.toString(),
        },
        fotoBaru: _fotoBaru.map((f) => f.file).toList(),
        hapusFotoIds: _hapusFotoIds.toList(),
      );
      if (!mounted) return;
      _snack(
        widget.isEdit
            ? 'Perubahan "${hasil.judul}" disimpan'
            : '"${hasil.judul}" berhasil dipasang!',
      );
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
      ..showSnackBar(
        SnackBar(
          content: Text(pesan),
          backgroundColor: error ? Colors.red : null,
        ),
      );
  }

  InputDecoration _dekorasi(String hint, {String? prefix}) => InputDecoration(
    hintText: hint,
    prefixText: prefix,
    counterText: '',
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
    child: Text(
      teks,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: EcoColors.navy,
      ),
    ),
  );

  Widget _kotakFoto({required Widget child, VoidCallback? onHapus}) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(width: 72, height: 72, child: child),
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

  Widget _bagianFoto({bool showLabel = true}) {
    final fotoLamaTampil = _fotoLama
        .where((f) => !_hapusFotoIds.contains(f.id))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showLabel) _label('Foto barang ($_jumlahFoto/$maksFoto)'),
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
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _errorFoto != null
                          ? Colors.red
                          : const Color(0xFFB9C79A),
                      width: 1.5,
                    ),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add, color: EcoColors.green, size: 22),
                    ],
                  ),
                ),
              ),
          ],
        ),
        if (_errorFoto != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _errorFoto!,
              style: const TextStyle(fontSize: 12, color: Colors.red),
            ),
          ),
      ],
    );
  }

  List<Widget> _detailBarangFields({bool compact = false}) {
    return [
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
        maxLines: compact ? 3 : 4,
        maxLength: 500,
        decoration: _dekorasi(
          'Ceritakan kondisi, ukuran, dan detail penting lainnya',
        ),
        validator: (v) =>
            (v == null || v.trim().isEmpty) ? 'Deskripsi wajib diisi' : null,
      ),

      if (compact)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [_label('Kategori'), _dropdownKategori()],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [_label('Kondisi'), _dropdownKondisi()],
              ),
            ),
          ],
        )
      else ...[
        _label('Kategori'),
        _dropdownKategori(),
        _label('Kondisi'),
        _dropdownKondisi(),
      ],

      _label('Tipe transaksi'),
      Row(
        children: [
          _pilihanTipe('donasi', 'Donasi'),
          const SizedBox(width: 10),
          _pilihanTipe('jual', 'Jual'),
        ],
      ),

      if (_tipe == 'jual') ...[
        _label('Harga'),
        TextFormField(
          controller: _hargaController,
          keyboardType: TextInputType.number,
          inputFormatters: const [RibuanInputFormatter()],
          decoration: _dekorasi('Contoh: 60.000', prefix: 'Rp '),
          validator: (v) {
            final angka = int.tryParse((v ?? '').replaceAll('.', '')) ?? 0;
            return angka <= 0
                ? 'Harga wajib diisi untuk barang yang dijual'
                : null;
          },
        ),
      ],
    ];
  }

  Widget _pilihanTipe(String tipe, String label) {
    final selected = _tipe == tipe;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _tipe = tipe),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            color: selected ? EcoColors.navy : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? EcoColors.navy : EcoColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : EcoColors.muted,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _dropdownKategori() => DropdownButtonFormField<String>(
    isExpanded: true,
    initialValue: _kategori,
    decoration: _dekorasi('Pilih kategori'),
    items: [
      for (final k in pilihanKategori)
        DropdownMenuItem(value: k.key, child: Text(k.value)),
    ],
    onChanged: (v) => setState(() => _kategori = v),
    validator: (v) => v == null ? 'Pilih kategori barang' : null,
  );

  Widget _dropdownKondisi() => DropdownButtonFormField<String>(
    isExpanded: true,
    initialValue: _kondisi,
    decoration: _dekorasi('Pilih kondisi'),
    items: [
      for (final k in pilihanKondisi)
        DropdownMenuItem(value: k.key, child: Text(k.value)),
    ],
    onChanged: (v) => setState(() => _kondisi = v),
    validator: (v) => v == null ? 'Pilih kondisi barang' : null,
  );

  void _pilihMetodeTambah(String metode) {
    setState(() {
      _codSelected = metode == 'cod';
      _kurirSelected = metode == 'kurir';
      _errorLokasi = null;
      if (_kurirSelected) _lokasiTerpilih = null;
    });
  }

  Widget _buildMetodeTambah() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Metode pengambilan'),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: EcoColors.border),
          ),
          child: Row(
            children: [
              _pilihanMetode('cod', 'Ketemuan (COD)'),
              _pilihanMetode('kurir', 'Kirim Kurir'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_codSelected)
          InkWell(
            onTap: _pilihLokasi,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(
                  color: _errorLokasi != null ? Colors.red : EcoColors.border,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    color: EcoColors.green,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _lokasiTerpilih?.nama ?? 'Pilih lokasi ketemuan',
                          style: const TextStyle(
                            color: EcoColors.navy,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _lokasiTerpilih?.alamat ??
                              'Pilih titik lokasi di peta',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: EcoColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: EcoColors.muted),
                ],
              ),
            ),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: EcoColors.border),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              children: [
                Icon(Icons.local_shipping_outlined, color: EcoColors.green),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Barang akan dikirim melalui kurir.',
                    style: TextStyle(color: EcoColors.navy),
                  ),
                ),
              ],
            ),
          ),
        if (_errorLokasi != null && _codSelected)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              _errorLokasi!,
              style: const TextStyle(fontSize: 12, color: Colors.red),
            ),
          ),
      ],
    );
  }

  Widget _pilihanMetode(String metode, String label) {
    final selected = metode == 'cod' ? _codSelected : _kurirSelected;
    return Expanded(
      child: InkWell(
        onTap: () => _pilihMetodeTambah(metode),
        borderRadius: BorderRadius.circular(24),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? EcoColors.navy : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : EcoColors.muted,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetodeDanLokasi() {
    if (!widget.isEdit) return _buildMetodeTambah();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8, top: 16),
          child: Text.rich(
            TextSpan(
              text: 'Metode Pengambilan Barang ',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: EcoColors.navy,
              ),
              children: const [
                TextSpan(
                  text: '*',
                  style: TextStyle(color: Colors.red),
                ),
              ],
            ),
          ),
        ),

        // Checkbox Metode Pengambilan
        Row(
          children: [
            InkWell(
              onTap: () {
                setState(() {
                  _codSelected = !_codSelected;
                });
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: _codSelected,
                        activeColor: EcoColors.green,
                        onChanged: (v) {
                          setState(() => _codSelected = v ?? false);
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      '🤝 Ketemuan Langsung (COD)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: EcoColors.navy,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 16),
            InkWell(
              onTap: () {
                setState(() {
                  _kurirSelected = !_kurirSelected;
                });
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: _kurirSelected,
                        activeColor: EcoColors.green,
                        onChanged: (v) {
                          setState(() => _kurirSelected = v ?? false);
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      '📦 Kirim via Kurir',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: EcoColors.navy,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        if (_codSelected) ...[
          const SizedBox(height: 18),
          const Text(
            'Lokasi Temu / COD',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: EcoColors.navy,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _pilihLokasi,
              icon: const Icon(Icons.map_outlined),
              label: Text(
                _lokasiTerpilih == null
                    ? 'Cari alamat atau pilih titik di peta'
                    : 'Ubah lokasi temu',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: EcoColors.green,
                side: const BorderSide(color: EcoColors.green),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          if (_lokasiTerpilih != null) ...[
            const SizedBox(height: 10),
            LokasiPetaPreview(lokasi: _lokasiTerpilih!, height: 170),
            const SizedBox(height: 8),
            Text(
              '${_lokasiTerpilih!.nama}\n${_lokasiTerpilih!.alamat}',
              style: const TextStyle(fontSize: 12, color: EcoColors.muted),
            ),
          ],
        ],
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
        title: Text(
          widget.isEdit ? 'Edit Barang' : 'Tambah Barang',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
          children: [
            _bagianFoto(),
            ..._detailBarangFields(compact: !widget.isEdit),
            _buildMetodeDanLokasi(),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey.shade200)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.grey.shade300),
                    minimumSize: const Size.fromHeight(48),
                    shape: const StadiumBorder(),
                    foregroundColor: EcoColors.navy,
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Batal',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: EcoColors.green,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                    elevation: 0,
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
                          widget.isEdit ? 'Simpan Perubahan' : 'Simpan Barang',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
