import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/services/lokasi_service.dart';

class LokasiPickerPage extends StatefulWidget {
  final LokasiPilihan? lokasiAwal;

  const LokasiPickerPage({super.key, this.lokasiAwal});

  @override
  State<LokasiPickerPage> createState() => _LokasiPickerPageState();
}

class _LokasiPickerPageState extends State<LokasiPickerPage> {
  static const _lokasiDefault = LatLng(-6.3650, 106.8286);

  final _mapController = MapController();
  final _searchController = TextEditingController();
  Timer? _searchTimer;
  Timer? _reverseTimer;
  LatLng _center = _lokasiDefault;
  LokasiPilihan? _lokasiTerpilih;
  List<LokasiPilihan> _hasilPencarian = [];
  bool _mencari = false;
  bool _mencariAlamat = false;
  String? _errorPencarian;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    final lokasi = widget.lokasiAwal;
    if (lokasi != null) {
      _center = LatLng(lokasi.latitude, lokasi.longitude);
      _lokasiTerpilih = lokasi;
      _searchController.text = lokasi.nama;
    }
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _reverseTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _jadwalkanPencarian(String query) {
    _searchTimer?.cancel();
    _reverseTimer?.cancel();
    _requestId++;
    if (query.trim().length < 3) {
      setState(() {
        _hasilPencarian = [];
        _mencari = false;
        _mencariAlamat = false;
        _errorPencarian = null;
        _lokasiTerpilih = null;
      });
      return;
    }

    setState(() {
      _hasilPencarian = [];
      _mencari = true;
      _errorPencarian = null;
      _lokasiTerpilih = null;
    });
    _searchTimer = Timer(const Duration(milliseconds: 1000), () {
      _cariLokasi(query.trim());
    });
  }

  Future<void> _cariLokasi(String query) async {
    final requestId = ++_requestId;
    try {
      final hasil = await LokasiService.cari(query);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _hasilPencarian = hasil;
        _mencari = false;
        _errorPencarian = hasil.isEmpty ? 'Lokasi tidak ditemukan.' : null;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _mencari = false;
        _errorPencarian =
            'Pencarian lokasi gagal. Periksa koneksi lalu coba lagi.';
      });
    }
  }

  void _pilihHasil(LokasiPilihan lokasi) {
    _reverseTimer?.cancel();
    _requestId++;
    final center = LatLng(lokasi.latitude, lokasi.longitude);
    setState(() {
      _center = center;
      _lokasiTerpilih = lokasi;
      _hasilPencarian = [];
      _mencari = false;
      _mencariAlamat = false;
      _errorPencarian = null;
      _searchController.text = lokasi.nama;
    });
    _mapController.move(center, 16);
  }

  void _posisiPetaBerubah(MapCamera camera, bool adaGesture) {
    if (!adaGesture) return;
    _reverseTimer?.cancel();
    final requestId = ++_requestId;
    setState(() {
      _center = camera.center;
      _lokasiTerpilih = null;
      _hasilPencarian = [];
      _mencariAlamat = true;
      _errorPencarian = null;
    });
    _reverseTimer = Timer(const Duration(milliseconds: 1000), () {
      _cariAlamat(camera.center, requestId);
    });
  }

  Future<void> _cariAlamat(LatLng center, int requestId) async {
    try {
      final lokasi = await LokasiService.cariAlamat(
        center.latitude,
        center.longitude,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _lokasiTerpilih = lokasi;
        _mencariAlamat = false;
        _searchController.text = lokasi.nama;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _mencariAlamat = false;
        _errorPencarian =
            'Alamat titik ini tidak dapat dimuat. Coba geser pin ke area lain.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EcoColors.cream,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: EcoColors.navy,
        title: const Text(
          'Pilih Lokasi Temu',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: _jadwalkanPencarian,
                  decoration: InputDecoration(
                    hintText: 'Cari tempat atau alamat',
                    prefixIcon: const Icon(
                      Icons.search,
                      color: EcoColors.green,
                    ),
                    suffixIcon: _mencari
                        ? const Padding(
                            padding: EdgeInsets.all(14),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : IconButton(
                            tooltip: 'Hapus pencarian',
                            onPressed: () {
                              _searchController.clear();
                              _jadwalkanPencarian('');
                            },
                            icon: const Icon(Icons.close),
                          ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                  ),
                ),
                if (_hasilPencarian.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    constraints: const BoxConstraints(maxHeight: 190),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: ListView(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      children: _hasilPencarian.map((lokasi) {
                        return ListTile(
                          dense: true,
                          leading: const Icon(
                            Icons.place_outlined,
                            color: EcoColors.green,
                          ),
                          title: Text(
                            lokasi.nama,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            lokasi.alamat,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => _pilihHasil(lokasi),
                        );
                      }).toList(),
                    ),
                  ),
                if (_errorPencarian != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _errorPencarian!,
                        style: const TextStyle(fontSize: 12, color: Colors.red),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _center,
                    initialZoom: 15,
                    minZoom: 3,
                    maxZoom: 19,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                    onPositionChanged: _posisiPetaBerubah,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.ecoswap_mobile',
                    ),
                    SimpleAttributionLayer.singleLink(
                      text: '© OpenStreetMap contributors',
                    ),
                  ],
                ),
                const IgnorePointer(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 34),
                    child: Icon(
                      Icons.location_pin,
                      size: 46,
                      color: EcoColors.green,
                    ),
                  ),
                ),
                if (_mencariAlamat)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Row(
                          children: const [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 8),
                            Text('Mencari alamat...'),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            color: Colors.white,
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _lokasiTerpilih?.nama ?? 'Geser peta untuk memilih titik',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: EcoColors.navy,
                    ),
                  ),
                  if (_lokasiTerpilih != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      _lokasiTerpilih!.alamat,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: EcoColors.muted,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: EcoColors.green,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: _lokasiTerpilih == null
                          ? null
                          : () => Navigator.pop(context, _lokasiTerpilih),
                      icon: const Icon(Icons.check),
                      label: const Text('Gunakan lokasi ini'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class LokasiPetaPreview extends StatelessWidget {
  final LokasiPilihan lokasi;
  final double height;

  const LokasiPetaPreview({super.key, required this.lokasi, this.height = 180});

  @override
  Widget build(BuildContext context) {
    final center = LatLng(lokasi.latitude, lokasi.longitude);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: height,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: center,
            initialZoom: 15,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.none,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.ecoswap_mobile',
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: center,
                  width: 44,
                  height: 44,
                  child: const Icon(
                    Icons.location_pin,
                    size: 42,
                    color: EcoColors.green,
                  ),
                ),
              ],
            ),
            SimpleAttributionLayer.singleLink(
              text: '© OpenStreetMap contributors',
            ),
          ],
        ),
      ),
    );
  }
}
