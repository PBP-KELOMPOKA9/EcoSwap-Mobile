import 'package:ecoswap_mobile/screens/login.dart';
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/screens/menu.dart';
import 'package:ecoswap_mobile/screens/profile.dart';
import 'package:ecoswap_mobile/screens/barang/katalog_page.dart';
import 'package:ecoswap_mobile/screens/barang/form_barang_page.dart';
import 'package:ecoswap_mobile/services/barang_events.dart';

class MainShell extends StatefulWidget {
  final int tabAwal;
  const MainShell({super.key, this.tabAwal = 0});

  static MainShellState? of(BuildContext context) =>
      context.findAncestorStateOfType<MainShellState>();

  @override
  State<MainShell> createState() => MainShellState();
}

class MainShellState extends State<MainShell> {
  late int _tab;

  final List<Widget> _halaman = const [
    MyHomePage(),
    KatalogPage(),
    _ChatSementaraPage(),
    ProfilePage(),
  ];

  @override
  void initState() {
    super.initState();
    _tab = widget.tabAwal;
  }

  void pindahTab(int index) => setState(() => _tab = index);

  Future<void> _tambahBarang() async {
    final request = context.read<CookieRequest>();
    if (!request.loggedIn && !LoginPage.isDemoLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Masuk dulu untuk memasang barang'),
        backgroundColor: Colors.red,
      ));
      return;
    }

    final tersimpan = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const FormBarangPage()),
    );
    if (tersimpan == true) {
      BarangEvents.beritahu();
      pindahTab(1);
    }
  }

  Widget _item(IconData icon, IconData iconAktif, String label, int index) {
    final aktif = _tab == index;
    final warna = aktif ? EcoColors.green : Colors.grey.shade600;
    return Expanded(
      child: InkWell(
        onTap: () => pindahTab(index),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(aktif ? iconAktif : icon, color: warna, size: 24),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: aktif ? FontWeight.bold : FontWeight.normal,
                  color: warna,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tombolTambah() {
    return Expanded(
      child: InkWell(
        onTap: _tambahBarang,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: EcoColors.lime,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.add, color: EcoColors.navy, size: 22),
              ),
              const SizedBox(height: 2),
              const Text(
                'Tambah',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: EcoColors.green,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) pindahTab(0);
      },
      child: Scaffold(
        body: IndexedStack(index: _tab, children: _halaman),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                _item(Icons.home_outlined, Icons.home_rounded, 'Beranda', 0),
                _item(Icons.grid_view_outlined, Icons.grid_view_rounded, 'Katalog', 1),
                _tombolTambah(),
                _item(Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, 'Chat', 2),
                _item(Icons.person_outline_rounded, Icons.person_rounded, 'Profil', 3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChatSementaraPage extends StatelessWidget {
  const _ChatSementaraPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EcoColors.cream,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: EcoColors.navy,
        automaticallyImplyLeading: false,
        title: const Text('Chat',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.chat_bubble_outline_rounded, size: 48, color: EcoColors.green),
              SizedBox(height: 12),
              Text('Fitur chat segera hadir',
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600, color: EcoColors.navy)),
            ],
          ),
        ),
      ),
    );
  }
}