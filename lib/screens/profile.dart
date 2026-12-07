import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:ecoswap_mobile/screens/login.dart';
import 'package:ecoswap_mobile/screens/menu.dart';
import 'package:ecoswap_mobile/screens/transaksi.dart';
import 'package:ecoswap_mobile/config/api_config.dart';

// pakai statefulwidget karena data profil bisa diedit dan langsung berubah di layar
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // data profil pengguna dimulai kosong biar user isi sendiri lewat tombol edit
  static String _namaLengkap = "";
  static String _email = "";
  static String _nomorWa = "";
  static String _domisili = "";
  static String _bio = "";
  static Uint8List? _fotoProfil;

  // fungsi buat milih foto profil dari galeri atau file komputer
  Future<void> _pilihFotoProfil() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    setState(() {
      _fotoProfil = bytes;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto profil berhasil diperbarui!'),
          backgroundColor: Color(0xFF00804C),
        ),
      );
    }
  }

  // ambil 2 huruf inisial dari nama lengkap buat ditampilin di avatar
  String _ambilInisial(String nama) {
    final bagian = nama.trim().split(RegExp(r'\s+'));
    if (bagian.isEmpty || bagian[0].isEmpty) return 'U';
    if (bagian.length == 1) return bagian[0][0].toUpperCase();
    return (bagian[0][0] + bagian[1][0]).toUpperCase();
  }

  // fungsi buat nampilin pop up edit profil dari bawah layar
  void _bukaModalEdit() {
    final namaController = TextEditingController(text: _namaLengkap);
    final emailController = TextEditingController(text: _email);
    final waController = TextEditingController(text: _nomorWa);
    final domisiliController = TextEditingController(text: _domisili);
    final bioController = TextEditingController(text: _bio);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // biar ukuran modal fleksibel dan ga kepotong
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          // biar form otomatis naik pas keyboard hp muncul
          padding: EdgeInsets.only(
            top: 24,
            left: 24,
            right: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Edit Profil Saya',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF001F3F),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 12),

                TextField(
                  controller: namaController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: waController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor WhatsApp Aktif',
                    prefixIcon: Icon(Icons.phone_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: domisiliController,
                  decoration: const InputDecoration(
                    labelText: 'Domisili',
                    prefixIcon: Icon(Icons.location_on_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: bioController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Biodata Singkat',
                    prefixIcon: Icon(Icons.info_outline),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),

                // tombol simpan perubahan
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00804C),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () {
                      // perbarui data profil di layar dengan inputan baru
                      setState(() {
                        _namaLengkap = namaController.text;
                        _email = emailController.text;
                        _nomorWa = waController.text;
                        _domisili = domisiliController.text;
                        _bio = bioController.text;
                      });
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Profil berhasil diperbarui!'),
                          backgroundColor: Color(0xFF00804C),
                        ),
                      );
                    },
                    child: const Text(
                      'Simpan Perubahan',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // akses sesi login django buat logout
    final request = context.watch<CookieRequest>();
    // pakai nama yang sudah diisi user, atau username login kalau nama masih kosong
    final displayName = _namaLengkap.trim().isNotEmpty
        ? _namaLengkap.trim()
        : (LoginPage.currentUsername.isNotEmpty
              ? LoginPage.currentUsername
              : 'Pengguna Baru');
    final displayDomisili = _domisili.trim().isNotEmpty
        ? _domisili.trim()
        : 'Domisili belum diisi';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6EC),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              // bagian header hijau
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
                decoration: const BoxDecoration(
                  color: Color(0xFFDCEAC9),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(28),
                  ),
                ),
                child: Column(
                  children: [
                    // baris logo ecoswap dan ikon lonceng
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Image.asset(
                          'assets/logo-ecoswap.png',
                          height: 36,
                          fit: BoxFit.contain,
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.notifications_none_rounded,
                            color: Color(0xFF001F3F),
                            size: 24,
                          ),
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Belum ada notifikasi baru.'),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // baris avatar inisial, nama, lokasi, rating, dan tombol pensil edit
                    Row(
                      children: [
                        // avatar profil yang bisa diklik buat upload/ganti foto
                        GestureDetector(
                          onTap: _pilihFotoProfil,
                          child: Stack(
                            children: [
                              CircleAvatar(
                                radius: 34,
                                backgroundColor: const Color(0xFFDCE830),
                                backgroundImage: _fotoProfil != null
                                    ? MemoryImage(_fotoProfil!)
                                    : null,
                                child: _fotoProfil == null
                                    ? Text(
                                        _ambilInisial(displayName),
                                        style: const TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF001F3F),
                                        ),
                                      )
                                    : null,
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF001F3F),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.5,
                                    ),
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
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF001F3F),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_outlined,
                                    size: 14,
                                    color: Colors.black54,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      displayDomisili,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.black54,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              // rating awal 0,0 sebelum ada transaksi & ulasan
                              Row(
                                children: [
                                  ...List.generate(
                                    5,
                                    (_) => const Icon(
                                      Icons.star_border_rounded,
                                      size: 16,
                                      color: Color(0xFFF59E0B),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Text(
                                    '0,0',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF001F3F),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        // ikon pensil buat buka form edit profil
                        IconButton(
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: Color(0xFF001F3F),
                          ),
                          onPressed: _bukaModalEdit,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // kartu putih statistik aktivitas akun
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          _buildStatItem('0', 'Didonasikan'),
                          Container(
                            height: 30,
                            width: 1,
                            color: Colors.grey.shade200,
                          ),
                          _buildStatItem('0', 'Terjual'),
                          Container(
                            height: 30,
                            width: 1,
                            color: Colors.grey.shade200,
                          ),
                          _buildStatItem('0', 'Didapat'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // daftar menu profil di bagian bawah
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Column(
                  children: [
                    _buildMenuTile(
                      icon: Icons.inventory_2_outlined,
                      title: 'Barang Saya',
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Menu Barang Saya segera hadir!'),
                          ),
                        );
                      },
                    ),
                    _buildMenuTile(
                      icon: Icons.favorite_border,
                      title: 'Wishlist',
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Menu Wishlist segera hadir!'),
                          ),
                        );
                      },
                    ),
                    _buildMenuTile(
                      icon: Icons.shopping_bag_outlined,
                      title: 'Transaksi',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const TransaksiPage(),
                          ),
                        );
                      },
                    ),
                    _buildMenuTile(
                      icon: Icons.access_time,
                      title: 'Riwayat',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const TransaksiPage(initialTab: 2),
                          ),
                        );
                      },
                    ),
                    _buildMenuTile(
                      icon: Icons.star_border,
                      title: 'Ulasan Saya',
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Menu Ulasan Saya segera hadir!'),
                          ),
                        );
                      },
                    ),
                    _buildMenuTile(
                      icon: Icons.grid_view_outlined,
                      title: 'Sistem Desain',
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Menu Sistem Desain segera hadir!'),
                          ),
                        );
                      },
                    ),

                    // tombol keluar (logout) warna merah
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 4),
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDE8E8),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.logout_rounded,
                          color: Colors.red,
                          size: 20,
                        ),
                      ),
                      title: const Text(
                        'Keluar',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.red,
                        ),
                      ),
                      onTap: () async {
                        String message = "Berhasil keluar!";
                        try {
                          // kirim permintaan logout
                          final response = await request.logout(
                            ApiConfig.url('/auth/logout/'),
                          );
                          message = response['message'] ?? message;
                        } catch (_) {
                          // abaikan kalau server django belum nyala
                        }

                        // reset status login dan data profil lokal
                        LoginPage.isDemoLoggedIn = false;
                        LoginPage.currentUsername = '';
                        _namaLengkap = "";
                        _email = "";
                        _nomorWa = "";
                        _domisili = "";
                        _bio = "";
                        _fotoProfil = null;

                        if (context.mounted) {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const LoginPage(),
                            ),
                          );
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(message)));
                        }
                      },
                    ),
                    Divider(height: 1, color: Colors.grey.shade200),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),

      // bar navigasi bawah: beranda, katalog, tambah (+), chat, profil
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: SafeArea(
          top: false,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildBottomItem(
                icon: Icons.home_outlined,
                label: 'Beranda',
                isActive: false,
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const MyHomePage()),
                  );
                },
              ),
              _buildBottomItem(
                icon: Icons.grid_view_rounded,
                label: 'Katalog',
                isActive: false,
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Halaman Katalog segera hadir!'),
                    ),
                  );
                },
              ),
              // tombol tengah (+)
              GestureDetector(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Fitur Tambah Barang segera hadir!'),
                    ),
                  );
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCE830),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.add,
                        color: Color(0xFF001F3F),
                        size: 22,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Tambah',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF00804C),
                      ),
                    ),
                  ],
                ),
              ),
              _buildBottomItem(
                icon: Icons.chat_bubble_outline_rounded,
                label: 'Chat',
                isActive: false,
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Fitur Chat segera hadir!')),
                  );
                },
              ),
              _buildBottomItem(
                icon: Icons.person_outline_rounded,
                label: 'Profil',
                isActive: true,
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }

  // cetakan angka statistik (didonasikan, terjual, didapat)
  Widget _buildStatItem(String count, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            count,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF00804C),
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      ),
    );
  }

  // cetakan baris menu biar kodenya rapi dan ga ngetik ulang
  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(vertical: 4),
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFE7F0DC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFF00804C), size: 20),
          ),
          title: Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF001F3F),
            ),
          ),
          trailing: const Icon(Icons.chevron_right, color: Colors.grey),
          onTap: onTap,
        ),
        Divider(height: 1, color: Colors.grey.shade200),
      ],
    );
  }

  // cetakan item navigasi bawah
  Widget _buildBottomItem({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    final color = isActive ? const Color(0xFF00804C) : Colors.grey.shade600;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
