import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/config/api_config.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/models/transaksi.dart';
import 'package:ecoswap_mobile/services/barang_events.dart';
import 'package:ecoswap_mobile/services/transaksi_service.dart';
import 'package:ecoswap_mobile/screens/login.dart';
import 'package:ecoswap_mobile/screens/register.dart';
import 'package:ecoswap_mobile/screens/transaksi.dart';
import 'package:ecoswap_mobile/screens/barang/barang_saya_page.dart';
import 'package:ecoswap_mobile/screens/barang/wishlist_page.dart';
import 'package:ecoswap_mobile/screens/ulasan/ulasan_saya_page.dart';

// halaman profil: data diri dari django, statistik, dan menu akun
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final TransaksiService _service;
  ProfilSaya? _profil;
  bool _loading = true;
  String? _error;
  bool _uploadFoto = false;
  bool _memuatEdit = false;

  @override
  void initState() {
    super.initState();
    _service = TransaksiService(context.read<CookieRequest>());
    _muat();
    // statistik ikut berubah kalau ada barang/transaksi yang berubah
    BarangEvents.perubahan.addListener(_muat);
  }

  @override
  void dispose() {
    BarangEvents.perubahan.removeListener(_muat);
    super.dispose();
  }

  Future<void> _muat() async {
    if (!mounted) return;
    if (!context.read<CookieRequest>().loggedIn) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final p = await _service.fetchProfil();
      if (!mounted) return;
      setState(() {
        _profil = p;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  void _snack(String teks, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(teks),
          backgroundColor: error ? Colors.red : EcoColors.navy,
        ),
      );
  }

  Future<void> _gantiFoto() async {
    final foto = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      imageQuality: 80,
    );
    if (foto == null) return;
    setState(() => _uploadFoto = true);
    try {
      final p = await _service.simpanProfil({}, foto: foto);
      if (!mounted) return;
      setState(() => _profil = p);
      _snack('Foto profil diperbarui');
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) setState(() => _uploadFoto = false);
    }
  }

  Future<void> _bukaEdit() async {
    if (_profil == null || _memuatEdit) return;
    setState(() => _memuatEdit = true);

    late final ProfilSaya p;
    try {
      p = await _service.fetchProfil();
    } catch (e) {
      if (mounted) {
        _snack(e.toString().replaceFirst('Exception: ', ''), error: true);
      }
      return;
    } finally {
      if (mounted) setState(() => _memuatEdit = false);
    }

    if (!mounted) return;
    setState(() => _profil = p);
    final hasil = await showModalBottomSheet<ProfilSaya>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _LembarEditProfil(profil: p, service: _service),
    );
    if (hasil != null && mounted) {
      setState(() => _profil = hasil);
      _snack('Profil berhasil diperbarui');
    }
  }

  Future<void> _keluar() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Keluar dari akun?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;

    final request = context.read<CookieRequest>();
    String pesan = 'Berhasil keluar';
    try {
      final res = await request.logout(ApiConfig.url('/auth/logout/'));
      pesan = res['message'] ?? pesan;
    } catch (_) {}
    LoginPage.currentUsername = '';
    await request.local.remove('ecoswap_username');
    await request.local.setString('cookies', jsonEncode(request.cookies));

    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  Future<void> _buka(Widget halaman) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => halaman));
    _muat();
  }

  // ===== potongan tampilan =====
  static String _inisial(String nama) {
    final bagian = nama
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (bagian.isEmpty) return '?';
    if (bagian.length == 1) return bagian.first[0].toUpperCase();
    return (bagian[0][0] + bagian[1][0]).toUpperCase();
  }

  Widget _avatar(ProfilSaya p) {
    final foto = p.fotoLengkap;
    return GestureDetector(
      onTap: _uploadFoto ? null : _gantiFoto,
      child: Stack(
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: EcoColors.lime,
            backgroundImage: foto != null ? NetworkImage(foto) : null,
            child: foto == null
                ? Text(
                    _inisial(p.namaTampil),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: EcoColors.navy,
                    ),
                  )
                : null,
          ),
          if (_uploadFoto)
            const Positioned.fill(
              child: CircleAvatar(
                backgroundColor: Colors.black38,
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: EcoColors.navy,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(
                Icons.camera_alt_rounded,
                size: 12,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bintang(double rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 1; i <= 5; i++)
          Icon(
            rating >= i
                ? Icons.star_rounded
                : (rating >= i - 0.5
                      ? Icons.star_half_rounded
                      : Icons.star_border_rounded),
            size: 16,
            color: const Color(0xFFF59E0B),
          ),
        const SizedBox(width: 6),
        Text(
          rating == 0
              ? 'Belum ada ulasan'
              : rating.toStringAsFixed(1).replaceAll('.', ','),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: EcoColors.navy,
          ),
        ),
      ],
    );
  }

  Widget _statItem(int angka, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            '$angka',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: EcoColors.green,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: EcoColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _garis() => Container(height: 30, width: 1, color: EcoColors.border);

  Widget _header(ProfilSaya p) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
      decoration: const BoxDecoration(
        color: EcoColors.sage,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(
                'assets/logo-ecoswap.png',
                height: 34,
                fit: BoxFit.contain,
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Edit profil',
                onPressed: _memuatEdit ? null : _bukaEdit,
                style: IconButton.styleFrom(backgroundColor: Colors.white),
                icon: const Icon(
                  Icons.edit_outlined,
                  color: EcoColors.navy,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _avatar(p),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.namaTampil,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: EcoColors.navy,
                      ),
                    ),
                    Text(
                      '@${p.username}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: EcoColors.softText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: EcoColors.muted,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            p.domisili.isNotEmpty
                                ? p.domisili
                                : 'Domisili belum diisi',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: EcoColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    _bintang(p.rating),
                  ],
                ),
              ),
            ],
          ),
          if (p.bio.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              p.bio,
              style: const TextStyle(
                fontSize: 13,
                height: 1.4,
                color: Color(0xFF1F2937),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                _statItem(p.didonasikan, 'Didonasikan'),
                _garis(),
                _statItem(p.terjual, 'Terjual'),
                _garis(),
                _statItem(p.didapat, 'Didapat'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _menu(
    IconData icon,
    String judul,
    VoidCallback onTap, {
    String? sub,
    Color warna = EcoColors.green,
    Color latar = EcoColors.soft,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: latar,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: warna, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      judul,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: warna == Colors.red
                            ? Colors.red
                            : EcoColors.navy,
                      ),
                    ),
                    if (sub != null)
                      Text(
                        sub,
                        style: const TextStyle(
                          fontSize: 12,
                          color: EcoColors.muted,
                        ),
                      ),
                  ],
                ),
              ),
              if (warna != Colors.red)
                const Icon(Icons.chevron_right_rounded, color: EcoColors.muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kartuMenu(List<Widget> isi) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: EcoColors.border),
      ),
      child: Column(children: isi),
    );
  }

  Widget _belumLogin() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/logo-ecoswap.png', height: 48),
            const SizedBox(height: 20),
            const Text(
              'Masuk untuk melihat profilmu',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: EcoColors.navy,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Kelola barang, wishlist, dan transaksimu dalam satu tempat.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: EcoColors.muted),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: EcoColors.green,
                  minimumSize: const Size.fromHeight(48),
                  shape: const StadiumBorder(),
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                ),
                child: const Text('Masuk'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: EcoColors.navy,
                  side: const BorderSide(color: EcoColors.border),
                  minimumSize: const Size.fromHeight(48),
                  shape: const StadiumBorder(),
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RegisterPage()),
                ),
                child: const Text('Daftar Akun Baru'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();

    Widget isi;
    if (!request.loggedIn) {
      isi = _belumLogin();
    } else if (_loading) {
      isi = const Center(
        child: CircularProgressIndicator(color: EcoColors.green),
      );
    } else if (_profil == null) {
      isi = Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 44,
                color: EcoColors.green,
              ),
              const SizedBox(height: 10),
              Text(
                _error ?? 'Gagal memuat profil',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: EcoColors.green),
                onPressed: () {
                  setState(() => _loading = true);
                  _muat();
                },
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    } else {
      final p = _profil!;
      isi = RefreshIndicator(
        color: EcoColors.green,
        onRefresh: _muat,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            _header(p),
            const SizedBox(height: 16),
            _kartuMenu([
              _menu(
                Icons.inventory_2_outlined,
                'Barang Saya',
                () => _buka(const BarangSayaPage()),
                sub: '${p.barangAktif} barang tersedia',
              ),
              _menu(
                Icons.favorite_border_rounded,
                'Wishlist',
                () => _buka(const WishlistPage()),
              ),
              _menu(
                Icons.swap_horiz_rounded,
                'Transaksi',
                () => _buka(const TransaksiPage()),
                sub: 'Permintaan masuk & pengajuanmu',
              ),
              _menu(
                Icons.history_rounded,
                'Riwayat',
                () => _buka(const TransaksiPage(initialTab: 2)),
              ),
              _menu(
                Icons.star_border_rounded,
                'Ulasan Saya',
                () => _buka(const UlasanSayaPage()),
                sub: p.jumlahUlasan > 0
                    ? '${p.jumlahUlasan} ulasan di barangmu'
                    : null,
              ),
            ]),
            _kartuMenu([
              _menu(
                Icons.logout_rounded,
                'Keluar',
                _keluar,
                warna: Colors.red,
                latar: const Color(0xFFFDE8E8),
              ),
            ]),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: EcoColors.cream,
      body: SafeArea(child: isi),
    );
  }
}

// lembar bawah buat edit data profil
class _LembarEditProfil extends StatefulWidget {
  final ProfilSaya profil;
  final TransaksiService service;
  const _LembarEditProfil({required this.profil, required this.service});

  @override
  State<_LembarEditProfil> createState() => _LembarEditProfilState();
}

class _LembarEditProfilState extends State<_LembarEditProfil> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _c;
  bool _menyimpan = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final p = widget.profil;
    _c = {
      'nama_lengkap': TextEditingController(text: p.namaTampil),
      'email': TextEditingController(text: p.email),
      'nomor_telepon': TextEditingController(text: p.nomorTelepon),
      'fakultas': TextEditingController(text: p.fakultas),
      'domisili': TextEditingController(text: p.domisili),
      'bio': TextEditingController(text: p.bio),
    };
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _menyimpan = true;
      _error = null;
    });
    try {
      final hasil = await widget.service.simpanProfil({
        for (final e in _c.entries) e.key: e.value.text.trim(),
      });
      if (!mounted) return;
      Navigator.pop(context, hasil);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _menyimpan = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  InputDecoration _dekor(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, size: 20),
    filled: true,
    fillColor: EcoColors.cream,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: EcoColors.green, width: 1.5),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: EcoColors.border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Edit Profil',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: EcoColors.navy,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _c['nama_lengkap'],
                decoration: _dekor(
                  'Nama lengkap',
                  Icons.person_outline_rounded,
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _c['email'],
                keyboardType: TextInputType.emailAddress,
                decoration: _dekor('Email', Icons.mail_outline_rounded),
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return null;
                  return t.contains('@') && t.contains('.')
                      ? null
                      : 'Format email tidak valid';
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _c['nomor_telepon'],
                keyboardType: TextInputType.phone,
                decoration: _dekor(
                  'Nomor WhatsApp (08xx / 62xx)',
                  Icons.phone_outlined,
                ),
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return null;
                  final valid = RegExp(r'^(08|62)\d{8,13}$').hasMatch(t);
                  return valid ? null : 'Harus angka diawali 08 atau 62';
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _c['fakultas'],
                decoration: _dekor('Fakultas', Icons.school_outlined),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _c['domisili'],
                decoration: _dekor(
                  'Domisili (contoh: Kukusan, Depok)',
                  Icons.location_on_outlined,
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _c['bio'],
                maxLines: 3,
                maxLength: 200,
                decoration: _dekor('Bio singkat', Icons.notes_rounded),
              ),
              if (_error != null) ...[
                Text(
                  _error!,
                  style: const TextStyle(color: Colors.red, fontSize: 13),
                ),
                const SizedBox(height: 8),
              ],
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: EcoColors.green,
                    minimumSize: const Size.fromHeight(50),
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
                      : const Text(
                          'Simpan Perubahan',
                          style: TextStyle(fontWeight: FontWeight.w700),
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
