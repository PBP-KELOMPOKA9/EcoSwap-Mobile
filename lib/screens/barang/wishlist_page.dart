import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/models/barang.dart';
import 'package:ecoswap_mobile/services/barang_service.dart';
import 'package:ecoswap_mobile/widgets/barang/barang_card.dart';
import 'package:ecoswap_mobile/screens/barang/detail_barang_page.dart';

// daftar barang yang disimpan user (tombol hati)
class WishlistPage extends StatefulWidget {
  const WishlistPage({super.key});

  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage> {
  late final BarangService _service;
  List<WishlistItem> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = BarangService(context.read<CookieRequest>());
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final hasil = await _service.fetchWishlist();
      for (final item in hasil) {
        item.barang.diWishlist = true; // semua yang di sini pasti tersimpan
      }
      if (!mounted) return;
      setState(() {
        _items = hasil;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  // tap hati = keluarin dari wishlist, langsung hilang dari daftar
  Future<void> _hapusDariWishlist(WishlistItem item) async {
    final index = _items.indexOf(item);
    setState(() => _items.remove(item));
    try {
      final masihTersimpan = await _service.toggleWishlist(item.barang.id);
      if (masihTersimpan) {
        // jaga-jaga kalau server malah nyimpen lagi, balikin ke daftar
        if (!mounted) return;
        setState(() => _items.insert(index, item));
        return;
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('"${item.barang.judul}" dihapus dari wishlist'),
        ));
    } catch (e) {
      if (!mounted) return;
      setState(() => _items.insert(index, item));
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.toString().replaceFirst('Exception: ', '')),
        backgroundColor: Colors.red,
      ));
    }
  }

  Future<void> _bukaDetail(WishlistItem item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
          builder: (context) => DetailBarangPage(barangId: item.barang.id)),
    );
    _muat(); // barang bisa aja udah berubah/dihapus pemiliknya
  }

  Widget _pesanTengah(IconData icon, String teks, {Widget? tombol}) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        Icon(icon, size: 48, color: EcoColors.green),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(teks,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: EcoColors.navy)),
        ),
        if (tombol != null) ...[
          const SizedBox(height: 12),
          Center(child: tombol),
        ],
      ],
    );
  }

  Widget _isi() {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: EcoColors.green));
    }
    if (_error != null) {
      return _pesanTengah(Icons.cloud_off_rounded, _error!,
          tombol: TextButton(onPressed: _muat, child: const Text('Coba lagi')));
    }
    if (_items.isEmpty) {
      return _pesanTengah(Icons.favorite_border,
          'Wishlist kamu masih kosong.\nTap ikon hati di katalog untuk menyimpan barang.');
    }
    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 250,
      ),
      itemCount: _items.length,
      itemBuilder: (context, i) {
        final item = _items[i];
        return BarangCard(
          barang: item.barang,
          onTap: () => _bukaDetail(item),
          onToggleWishlist: () => _hapusDariWishlist(item),
        );
      },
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
        title: const Text('Wishlist',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
      ),
      body: RefreshIndicator(
        color: EcoColors.green,
        onRefresh: _muat,
        child: _isi(),
      ),
    );
  }
}