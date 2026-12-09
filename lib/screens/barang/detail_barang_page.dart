import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/models/barang.dart';
import 'package:ecoswap_mobile/services/barang_service.dart';
import 'package:ecoswap_mobile/widgets/barang/barang_card.dart';
import 'package:ecoswap_mobile/screens/barang/form_barang_page.dart';
import 'package:ecoswap_mobile/screens/ulasan/daftar_ulasan_page.dart';
import 'package:ecoswap_mobile/screens/barang/lokasi_picker_page.dart';
import 'package:ecoswap_mobile/services/lokasi_service.dart';
import 'package:ecoswap_mobile/services/transaksi_service.dart';
import 'package:ecoswap_mobile/screens/transaksi.dart';
import 'package:ecoswap_mobile/screens/login.dart';
import 'package:ecoswap_mobile/screens/chat/chat_room_page.dart';
import 'package:ecoswap_mobile/services/chat_service.dart';

// halaman detail barang. tampilan bawahnya beda untuk pemilik dan pencari
class DetailBarangPage extends StatefulWidget {
  final int barangId;
  const DetailBarangPage({super.key, required this.barangId});

  @override
  State<DetailBarangPage> createState() => _DetailBarangPageState();
}

class _DetailBarangPageState extends State<DetailBarangPage> {
  late BarangService _service;
  late Future<Barang> _future;
  int _fotoAktif = 0;
  bool _adaPerubahan =
      false; // dikirim balik ke katalog biar katalog ikut refresh

  @override
  void initState() {
    super.initState();
    _service = BarangService(context.read<CookieRequest>());
    _future = _service.fetchDetail(widget.barangId);
  }

  void _muatUlang() {
    setState(() => _future = _service.fetchDetail(widget.barangId));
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

  Future<void> _toggleWishlist(Barang barang) async {
    final sebelumnya = barang.diWishlist;
    setState(() => barang.diWishlist = !sebelumnya);
    try {
      final tersimpan = await _service.toggleWishlist(barang.id);
      setState(() => barang.diWishlist = tersimpan);
      _adaPerubahan = true;
      _snack(tersimpan ? 'Disimpan ke wishlist' : 'Dihapus dari wishlist');
    } catch (e) {
      setState(() => barang.diWishlist = sebelumnya);
      _snack('Masuk dulu untuk menyimpan barang ke wishlist', error: true);
    }
  }

  Future<void> _konfirmasiHapus(Barang barang) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus barang?'),
        content: Text(
          '"${barang.judul}" akan dihapus permanen beserta fotonya. Tindakan ini tidak bisa dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    try {
      await _service.hapusBarang(barang.id);
      if (!mounted) return;
      _snack('"${barang.judul}" sudah dihapus');
      Navigator.pop(
        context,
        true,
      ); // balik ke halaman sebelumnya + minta refresh
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''), error: true);
    }
  }

  // ===== tombol yang nyambung ke modul lain =====
  // buka lembar bawah buat nulis pesan, lalu kirim pengajuan ke modul transaksi
  Future<void> _ajukanMinat(Barang barang) async {
    final request = context.read<CookieRequest>();
    if (!request.loggedIn) {
      _snack('Masuk dulu untuk mengajukan minat', error: true);
      return;
    }

    final terkirim = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _LembarAjukanMinat(
        barang: barang,
        service: TransaksiService(request),
      ),
    );

    if (terkirim == true && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('Pengajuan untuk "${barang.judul}" terkirim'),
          backgroundColor: EcoColors.green,
          action: SnackBarAction(
            label: 'LIHAT',
            textColor: EcoColors.lime,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TransaksiPage(initialTab: 1)),
            ),
          ),
        ));
    }
  }

  Future<void> _chatPemilik(Barang barang) async {
    try {
      // Memulai atau mengambil percakapan dengan pemilik barang.
      final percakapan = await ChatService.mulaiPercakapan(barang.id);

      if (!mounted) return;

      // Tentukan username lawan bicara.
      final usernameSaya = LoginPage.currentUsername;

      final lawanBicara = percakapan.pembeli == usernameSaya
          ? percakapan.penjual
          : percakapan.pembeli;

      // Buka halaman ruang chat.
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatRoomPage(
            percakapan: percakapan,
            lawanBicara: lawanBicara,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      _snack(
        'Gagal membuka chat: ${e.toString().replaceFirst('Exception: ', '')}',
        error: true,
      );
    }
  }

  Future<void> _editBarang(Barang barang) async {
    final tersimpan = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => FormBarangPage(barang: barang)),
    );
    if (tersimpan == true) {
      _adaPerubahan = true;
      _muatUlang();
    }
  }

  // ===== potongan tampilan =====
  Widget _galeri(Barang barang) {
    return SizedBox(
      height: 300,
      child: Stack(
        children: [
          if (barang.foto.isEmpty)
            const FotoBarangBox(url: null, height: 300)
          else
            PageView.builder(
              itemCount: barang.foto.length,
              onPageChanged: (i) => setState(() => _fotoAktif = i),
              itemBuilder: (context, i) =>
                  FotoBarangBox(url: barang.foto[i].fullUrl, height: 300),
            ),
          Positioned(
            top: 12,
            left: 12,
            child: _tombolBulat(
              Icons.arrow_back,
              'Kembali',
              () => Navigator.pop(context, _adaPerubahan),
            ),
          ),
          if (!barang.isPemilik)
            Positioned(
              top: 12,
              right: 12,
              child: _tombolBulat(
                barang.diWishlist ? Icons.favorite : Icons.favorite_border,
                barang.diWishlist
                    ? 'Hapus dari wishlist'
                    : 'Simpan ke wishlist',
                () => _toggleWishlist(barang),
                warna: barang.diWishlist
                    ? const Color(0xFFE05252)
                    : EcoColors.navy,
              ),
            ),
          if (barang.foto.length > 1)
            Positioned(
              bottom: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: EcoColors.navy.withOpacity(0.75),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${_fotoAktif + 1} / ${barang.foto.length} foto',
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tombolBulat(
    IconData icon,
    String tooltip,
    VoidCallback onTap, {
    Color warna = EcoColors.navy,
  }) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 1,
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon, color: warna),
        onPressed: onTap,
      ),
    );
  }

  Widget _kotakInfo(String label, String isi) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: EcoColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: EcoColors.muted),
            ),
            const SizedBox(height: 2),
            Text(
              isi,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: EcoColors.navy,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _judulBagian(String teks) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      teks,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: EcoColors.navy,
      ),
    ),
  );

  Widget _isi(Barang barang) {
    final warnaStatus = barang.isTersedia
        ? EcoColors.soft
        : const Color(0xFFFFF3D6);
    final teksStatus = barang.isTersedia
        ? EcoColors.softText
        : const Color(0xFF8A5A00);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TipeBadge(tipe: barang.tipe, label: barang.tipeLabel),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: warnaStatus,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  barang.statusLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: teksStatus,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            barang.judul,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: EcoColors.navy,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            barang.hargaLabel,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: EcoColors.green,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _kotakInfo('Kategori', barang.kategoriLabel),
              const SizedBox(width: 8),
              _kotakInfo('Kondisi', barang.kondisiLabel),
            ],
          ),
          const SizedBox(height: 18),
          _judulBagian('Deskripsi'),
          Text(
            barang.deskripsi,
            style: const TextStyle(
              fontSize: 13,
              height: 1.55,
              color: Color(0xFF3E4757),
            ),
          ),
          const SizedBox(height: 18),
          _judulBagian('Metode pengambilan'),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: EcoColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  barang.metodePengambilan == 'kurir'
                      ? Icons.local_shipping_outlined
                      : Icons.place_outlined,
                  color: EcoColors.green,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        barang.metodePengambilanLabel,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: EcoColors.navy,
                        ),
                      ),
                      if (barang.lokasi != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          barang.lokasi!.alamatLengkap.isNotEmpty
                              ? '${barang.lokasi!.namaTempat} (${barang.lokasi!.alamatLengkap})'
                              : barang.lokasi!.namaTempat,
                          style: const TextStyle(
                            fontSize: 12,
                            color: EcoColors.muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (barang.lokasi != null) ...[
            const SizedBox(height: 10),
            LokasiPetaPreview(
              lokasi: LokasiPilihan(
                nama: barang.lokasi!.namaTempat,
                alamat: barang.lokasi!.alamatLengkap.isNotEmpty
                    ? barang.lokasi!.alamatLengkap
                    : barang.lokasi!.namaTempat,
                latitude: barang.lokasi!.latitude,
                longitude: barang.lokasi!.longitude,
              ),
            ),
          ],
          if (!barang.isPemilik) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: EcoColors.border),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: EcoColors.navy,
                    child: Text(
                      barang.pemilikUsername.isNotEmpty
                          ? barang.pemilikUsername[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          barang.pemilikUsername,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: EcoColors.navy,
                          ),
                        ),
                        const Text(
                          'Pemilik barang',
                          style: TextStyle(
                            fontSize: 12,
                            color: EcoColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          _judulBagian('Ulasan & Rating'),
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DaftarUlasanPage.barang(
                    barangId: barang.id,
                    barangJudul: barang.judul,
                  ),
                ),
              );
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: EcoColors.border),
              ),
              child: const Row(
                children: [
                  Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 24),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Lihat & Tulis Ulasan Barang',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: EcoColors.navy,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Cek rating pembeli atau bagikan pengalamanmu',
                          style: TextStyle(
                            fontSize: 12,
                            color: EcoColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: EcoColors.muted),
                ],
              ),
            ),
          ),
          if (!barang.isPemilik) ...[
            const SizedBox(height: 10),
            InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DaftarUlasanPage.pengguna(
                      userId: barang.pemilikId,
                      username: barang.pemilikUsername,
                    ),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: EcoColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.person_search_outlined,
                      color: EcoColors.green,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Lihat semua ulasan ${barang.pemilikUsername}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: EcoColors.navy,
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: EcoColors.muted),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // bar bawah: pencari -> chat & ajukan minat, pemilik -> edit & hapus
  Widget _barBawah(Barang barang) {
    final gayaGaris = OutlinedButton.styleFrom(
      foregroundColor: EcoColors.green,
      side: const BorderSide(color: EcoColors.green, width: 1.5),
      minimumSize: const Size.fromHeight(48),
      shape: const StadiumBorder(),
    );
    final gayaIsi = FilledButton.styleFrom(
      backgroundColor: EcoColors.green,
      minimumSize: const Size.fromHeight(48),
      shape: const StadiumBorder(),
    );

    final List<Widget> tombol = barang.isPemilik
        ? [
            Expanded(
              child: OutlinedButton.icon(
                style: gayaGaris.copyWith(
                  foregroundColor: const WidgetStatePropertyAll(Colors.red),
                  side: const WidgetStatePropertyAll(
                    BorderSide(color: Color(0xFFE5B4B4), width: 1.5),
                  ),
                ),
                onPressed: () => _konfirmasiHapus(barang),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Hapus'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                style: gayaIsi,
                onPressed: () => _editBarang(barang),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit Barang'),
              ),
            ),
          ]
        : [
            Expanded(
              child: OutlinedButton.icon(
                style: gayaGaris,
                onPressed: () => _chatPemilik(barang),
                icon: const Icon(Icons.chat_bubble_outline),
                label: const Text('Chat Pemilik'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                style: gayaIsi,
                onPressed: barang.isTersedia
                    ? () => _ajukanMinat(barang)
                    : null,
                child: Text(
                  barang.isTersedia ? 'Ajukan Minat' : 'Tidak Tersedia',
                ),
              ),
            ),
          ];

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
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) Navigator.pop(context, _adaPerubahan);
      },
      child: Scaffold(
        backgroundColor: EcoColors.cream,
        body: FutureBuilder<Barang>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: EcoColors.green),
              );
            }
            if (snapshot.hasError || !snapshot.hasData) {
              return SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 48,
                          color: EcoColors.green,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Barang tidak bisa dimuat',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: EcoColors.navy,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Mungkin barang sudah dihapus atau koneksi terputus.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: EcoColors.muted,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: EcoColors.green,
                          ),
                          onPressed: _muatUlang,
                          child: const Text('Coba lagi'),
                        ),
                        TextButton(
                          onPressed: () =>
                              Navigator.pop(context, _adaPerubahan),
                          child: const Text('Kembali'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            final barang = snapshot.data!;
            return Column(
              children: [
                Expanded(
                  child: RefreshIndicator(
                    color: EcoColors.green,
                    onRefresh: () async => _muatUlang(),
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        SafeArea(bottom: false, child: _galeri(barang)),
                        _isi(barang),
                      ],
                    ),
                  ),
                ),
                _barBawah(barang),
              ],
            );
          },
        ),
      ),
    );
  }
}

// lembar bawah "ajukan minat": pesan singkat ke pemilik + tombol kirim
class _LembarAjukanMinat extends StatefulWidget {
  final Barang barang;
  final TransaksiService service;
  const _LembarAjukanMinat({required this.barang, required this.service});

  @override
  State<_LembarAjukanMinat> createState() => _LembarAjukanMinatState();
}

class _LembarAjukanMinatState extends State<_LembarAjukanMinat> {
  late final TextEditingController _pesan;
  bool _mengirim = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _pesan = TextEditingController(
      text: widget.barang.isDonasi
          ? 'Halo kak, aku tertarik sama "${widget.barang.judul}". Boleh aku ambil?'
          : 'Halo kak, aku tertarik beli "${widget.barang.judul}". Masih tersedia?',
    );
  }

  @override
  void dispose() {
    _pesan.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    setState(() {
      _mengirim = true;
      _error = null;
    });
    try {
      await widget.service.ajukan(widget.barang.id, _pesan.text.trim());
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _mengirim = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.barang;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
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
          const Text('Ajukan Minat',
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w800, color: EcoColors.navy)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: EcoColors.cream,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 52,
                  child: FotoBarangBox(
                    url: b.fotoUtama,
                    height: 52,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.judul,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, color: EcoColors.navy)),
                      const SizedBox(height: 2),
                      Text('${b.hargaLabel} · ${b.pemilikUsername}',
                          style: const TextStyle(fontSize: 12, color: EcoColors.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('Pesan untuk pemilik',
              style: TextStyle(fontWeight: FontWeight.w700, color: EcoColors.navy)),
          const SizedBox(height: 8),
          TextField(
            controller: _pesan,
            maxLines: 3,
            maxLength: 300,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.all(14),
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
            ),
          ),
          if (_error != null) ...[
            Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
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
              onPressed: _mengirim ? null : _kirim,
              child: _mengirim
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : const Text('Kirim Pengajuan',
                      style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}