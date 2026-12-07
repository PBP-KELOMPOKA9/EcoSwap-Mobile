import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/models/barang.dart';
import 'package:ecoswap_mobile/services/barang_service.dart';

const int maksFoto = 5;

class _AreaKampus {
  final String nama;
  final String detail;
  final double lat;
  final double lng;
  const _AreaKampus(this.nama, this.detail, this.lat, this.lng);
}

const List<_AreaKampus> _listAreaKampus = [
  _AreaKampus('Kutek (Kukusan Teknik)', 'Jl. Teknik Baru, Kukusan, Beji, Depok', -6.3688, 106.8242),
  _AreaKampus('Fasilkom UI', 'Fakultas Ilmu Komputer, Universitas Indonesia', -6.3645, 106.8286),
  _AreaKampus('Margonda (Margo City / Detos)', 'Jl. Margonda Raya, Beji, Depok', -6.3712, 106.8324),
  _AreaKampus('Stasiun UI', 'Stasiun Universitas Indonesia, Pondok Cina', -6.3606, 106.8317),
  _AreaKampus('Stasiun Pondok Cina (Pocin)', 'Pondok Cina, Beji, Depok', -6.3689, 106.8322),
  _AreaKampus('Kukel (Kukusan Kelurahan)', 'Kukusan, Beji, Depok', -6.3601, 106.8211),
  _AreaKampus('Perpustakaan Pusat UI', 'Universitas Indonesia, Depok', -6.3653, 106.8298),
  _AreaKampus('Vokasi UI', 'Program Pendidikan Vokasi UI, Depok', -6.3725, 106.8272),
  _AreaKampus('Balairung UI', 'Universitas Indonesia, Depok', -6.3629, 106.8281),
];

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
  final _lokasiSearchController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  late BarangService _service;

  String? _kategori;
  String? _kondisi;
  String _tipe = 'jual';

  // metode pengambilan barang (checkbox)
  bool _codSelected = true;
  bool _kurirSelected = false;

  // koordinat peta & zoom
  double _currentLat = -6.3650;
  double _currentLng = 106.8286;
  int _zoomLevel = 15;
  Offset _panOffset = Offset.zero;
  Timer? _geocodeTimer;

  // pencarian saran lokasi
  List<_AreaKampus> _filteredSuggestions = [];
  bool _showSuggestions = false;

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

      final m = b.metodePengambilan;
      _codSelected = m == 'cod' || m == 'keduanya' || m.isEmpty;
      _kurirSelected = m == 'kurir' || m == 'keduanya';

      if (b.lokasi != null) {
        _lokasiSearchController.text = b.lokasi!.namaTempat;
        _currentLat = b.lokasi!.latitude;
        _currentLng = b.lokasi!.longitude;
      }
      _fotoLama = List.of(b.foto);
    }
  }

  @override
  void dispose() {
    _geocodeTimer?.cancel();
    _judulController.dispose();
    _deskripsiController.dispose();
    _hargaController.dispose();
    _lokasiSearchController.dispose();
    super.dispose();
  }

  void _triggerReverseGeocode() {
    _geocodeTimer?.cancel();
    _geocodeTimer = Timer(const Duration(milliseconds: 500), () async {
      try {
        final uri = Uri.parse(
          'https://nominatim.openstreetmap.org/reverse?format=json&lat=$_currentLat&lon=$_currentLng',
        );
        final response = await http.get(uri, headers: {
          'User-Agent': 'EcoSwapMobile/1.0',
        });
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data != null && data['display_name'] != null) {
            final String full = data['display_name'].toString();
            final parts = full.split(',');
            final name = parts.take(2).join(',').trim();
            if (mounted && name.isNotEmpty) {
              setState(() {
                _lokasiSearchController.text = name;
              });
            }
          }
        }
      } catch (_) {}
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
    final metodeValid = _codSelected || _kurirSelected;

    setState(() => _errorFoto = fotoValid ? null : 'Unggah minimal 1 foto barang');

    if (!metodeValid) {
      _snack('Pilih setidaknya satu metode pengambilan barang', error: true);
      return;
    }

    if (!formValid || !fotoValid) return;

    setState(() => _menyimpan = true);
    try {
      final dataLokasi = _lokasiSearchController.text.trim();
      final hasil = await _service.simpanBarang(
        id: widget.barang?.id,
        data: {
          'judul': _judulController.text.trim(),
          'deskripsi': _deskripsiController.text.trim(),
          'kategori': _kategori!,
          'kondisi': _kondisi!,
          'tipe': _tipe,
          'harga': _tipe == 'jual' ? _hargaController.text.trim() : '0',
          'metode_pengambilan': _metodeComputed,
          if (dataLokasi.isNotEmpty) 'nama_tempat': dataLokasi,
          if (dataLokasi.isNotEmpty) 'lokasi_nama': dataLokasi,
          'latitude': _currentLat.toString(),
          'longitude': _currentLng.toString(),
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

  Widget _buildMapWidget() {
    final n = math.pow(2, _zoomLevel);
    final tileX = ((_currentLng + 180.0) / 360.0 * n).floor();
    final latRad = _currentLat * math.pi / 180.0;
    final tileY = ((1.0 - math.log(math.tan(latRad) + (1.0 / math.cos(latRad))) / math.pi) / 2.0 * n).floor();

    final locationText = _lokasiSearchController.text.trim().isNotEmpty
        ? _lokasiSearchController.text.trim()
        : 'Geser pin di peta atau cari tempat di atas';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 220,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade300),
            color: const Color(0xFFE5E7EB),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              children: [
                // Peta yang bisa diklik atau diseret
                GestureDetector(
                  onPanUpdate: (details) {
                    setState(() {
                      _panOffset += details.delta;
                      _currentLat -= details.delta.dy * 0.00005;
                      _currentLng -= details.delta.dx * 0.00005;
                    });
                    _triggerReverseGeocode();
                  },
                  child: Stack(
                    children: [
                      for (int dx = -1; dx <= 1; dx++)
                        for (int dy = -1; dy <= 1; dy++)
                          Positioned(
                            left: (dx * 256.0) + _panOffset.dx + 120,
                            top: (dy * 256.0) + _panOffset.dy + 50,
                            width: 256,
                            height: 256,
                            child: Image.network(
                              'https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/$_zoomLevel/${tileY + dy}/${tileX + dx}',
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Container(
                                color: const Color(0xFFE7F0DC),
                                child: const Center(
                                  child: Icon(Icons.map_outlined, color: EcoColors.green),
                                ),
                              ),
                            ),
                          ),
                    ],
                  ),
                ),

                // Tombol Zoom + dan -
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: () {
                            if (_zoomLevel < 18) {
                              setState(() => _zoomLevel++);
                            }
                          },
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            child: Icon(Icons.add, size: 20, color: Colors.black87),
                          ),
                        ),
                        Divider(height: 1, color: Colors.grey.shade300),
                        InkWell(
                          onTap: () {
                            if (_zoomLevel > 11) {
                              setState(() => _zoomLevel--);
                            }
                          },
                          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(8)),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            child: Icon(Icons.remove, size: 20, color: Colors.black87),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Pin Lokasi Biru di Tengah Peta yang Bisa Diseret (Draggable Pin)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: GestureDetector(
                      onPanUpdate: (details) {
                        setState(() {
                          _panOffset += details.delta;
                          _currentLat -= details.delta.dy * 0.00005;
                          _currentLng -= details.delta.dx * 0.00005;
                        });
                        _triggerReverseGeocode();
                      },
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2)),
                          ],
                        ),
                        child: const Icon(
                          Icons.location_on,
                          size: 40,
                          color: Color(0xFF1976D2),
                        ),
                      ),
                    ),
                  ),
                ),

                // Atribusi Peta (Leaflet | Tiles © Esri)
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('🇺🇦 ', style: TextStyle(fontSize: 10)),
                        Text(
                          'Leaflet | Tiles © Esri',
                          style: TextStyle(fontSize: 10, color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.location_on_outlined, color: EcoColors.green, size: 18),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                locationText,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: EcoColors.green,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetodeDanLokasi() {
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

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _lokasiSearchController,
                onChanged: (val) {
                  setState(() {
                    if (val.trim().isEmpty) {
                      _filteredSuggestions = [];
                      _showSuggestions = false;
                    } else {
                      _filteredSuggestions = _listAreaKampus
                          .where((a) =>
                      a.nama.toLowerCase().contains(val.toLowerCase()) ||
                          a.detail.toLowerCase().contains(val.toLowerCase()))
                          .toList();
                      _showSuggestions = _filteredSuggestions.isNotEmpty;
                    }
                  });
                },
                decoration: InputDecoration(
                  hintText:
                  'Cari area kampus, stasiun, atau kos (cth: Kutek, Margonda, Fasilkom UI)...',
                  hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
                  prefixIcon: const Icon(Icons.search, color: Color(0xFF1976D2)),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                    const BorderSide(color: EcoColors.green, width: 1.5),
                  ),
                ),
              ),

              if (_showSuggestions)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: _filteredSuggestions.map((area) {
                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.location_on,
                            color: EcoColors.green, size: 20),
                        title: Text(area.nama,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600)),
                        subtitle: Text(area.detail,
                            style: const TextStyle(fontSize: 11, color: Colors.grey)),
                        onTap: () {
                          setState(() {
                            _lokasiSearchController.text = area.nama;
                            _currentLat = area.lat;
                            _currentLng = area.lng;
                            _panOffset = Offset.zero;
                            _showSuggestions = false;
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 12),
          _buildMapWidget(),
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

            // Bagian Metode Pengambilan (Checkbox COD / Kurir) dan Lokasi Temu / Map Peta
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
                  child: const Text(
                    'Batal',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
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
                        strokeWidth: 2.5, color: Colors.white),
                  )
                      : Text(
                    widget.isEdit ? 'Simpan Perubahan' : 'Simpan Barang',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.bold),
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