import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ecoswap_mobile/models/conversation.dart';
import 'package:ecoswap_mobile/screens/login.dart';
import 'package:ecoswap_mobile/services/chat_service.dart';
import 'package:ecoswap_mobile/screens/chat/chat_room_page.dart';
import 'package:ecoswap_mobile/screens/chat/notification_page.dart';

class ChatListPage extends StatefulWidget {
  final bool isActive;

  const ChatListPage({super.key, this.isActive = false});

  @override
  State<ChatListPage> createState() => _ChatListPageState();
}

class _ChatListPageState extends State<ChatListPage> {
  late Future<List<Conversation>> _futurePercakapan;

  // Menyimpan jumlah notifikasi yang belum dibaca.
  int _jumlahNotifikasiBelumDibaca = 0;

  // Timer untuk memperbarui jumlah notifikasi secara berkala.
  Timer? _timerNotifikasi;

  @override
  void initState() {
    super.initState();

    _futurePercakapan = ChatService.fetchPercakapan();

    // Mengambil jumlah notifikasi saat halaman pertama kali dibuka.
    _muatJumlahNotifikasi();

    // Memeriksa notifikasi baru setiap 5 detik.
    _timerNotifikasi = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _muatJumlahNotifikasi(),
    );
  }

  @override
  void didUpdateWidget(covariant ChatListPage oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Memuat ulang percakapan ketika tab Chat dibuka.
    if (!oldWidget.isActive && widget.isActive) {
      _muatUlang();
      _muatJumlahNotifikasi();
    }
  }

  // Mengambil jumlah notifikasi yang belum dibaca.
  Future<void> _muatJumlahNotifikasi() async {
    try {
      final daftarNotifikasi = await ChatService.fetchNotifikasi();

      final jumlah = daftarNotifikasi
          .where((notifikasi) => !notifikasi.sudahDibaca)
          .length;

      if (!mounted) return;

      if (_jumlahNotifikasiBelumDibaca != jumlah) {
        setState(() {
          _jumlahNotifikasiBelumDibaca = jumlah;
        });
      }
    } catch (e) {
      // Kegagalan mengambil notifikasi tidak mengganggu halaman chat.
    }
  }

  // Memuat ulang daftar percakapan.
  Future<void> _muatUlang() async {
    setState(() {
      _futurePercakapan = ChatService.fetchPercakapan();
    });

    await _futurePercakapan;
  }

  // Menentukan lawan bicara berdasarkan akun yang sedang login.
  String _namaLawanBicara(Conversation percakapan) {
    final username = LoginPage.currentUsername;

    if (username == percakapan.pembeli) {
      return percakapan.penjual;
    } else {
      return percakapan.pembeli;
    }
  }

  // Membuka ruang chat berdasarkan percakapan yang dipilih.
  Future<void> _bukaChat(Conversation percakapan) async {
    final lawanBicara = _namaLawanBicara(percakapan);

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            ChatRoomPage(percakapan: percakapan, lawanBicara: lawanBicara),
      ),
    );

    if (!mounted) return;

    // Memperbarui daftar percakapan dan jumlah notifikasi.
    await _muatUlang();
    await _muatJumlahNotifikasi();
  }

  // Membuka halaman notifikasi.
  Future<void> _bukaNotifikasi() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const NotificationPage()),
    );

    if (!mounted) return;

    // Memperbarui data setelah kembali dari halaman notifikasi.
    await _muatUlang();
    await _muatJumlahNotifikasi();
  }

  @override
  void dispose() {
    // Menghentikan timer ketika halaman ditutup.
    _timerNotifikasi?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6EC),
      appBar: AppBar(
        title: const Text(
          'Chat',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF001F3F),
        surfaceTintColor: Colors.white,
        automaticallyImplyLeading: false,
        actions: [
          // Tombol notifikasi dengan badge jumlah pesan belum dibaca.
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                onPressed: _bukaNotifikasi,
                icon: const Icon(Icons.notifications_none_rounded),
                tooltip: 'Notifikasi',
              ),

              if (_jumlahNotifikasiBelumDibaca > 0)
                Positioned(
                  right: 4,
                  top: 4,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(
                      minWidth: 18,
                      minHeight: 18,
                    ),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      _jumlahNotifikasiBelumDibaca > 99
                          ? '99+'
                          : '$_jumlahNotifikasiBelumDibaca',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: FutureBuilder<List<Conversation>>(
        future: _futurePercakapan,
        builder: (context, snapshot) {
          // Sedang mengambil data dari backend.
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // Terjadi kesalahan ketika mengambil data.
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Gagal memuat percakapan.',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('${snapshot.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _muatUlang,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final percakapan = snapshot.data ?? [];

          // Belum ada percakapan.
          if (percakapan.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 56,
                      color: Color(0xFF00804C),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Belum Ada Percakapan',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF001F3F),
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Mulai percakapan dengan penjual atau pembeli '
                      'untuk berkomunikasi di EcoSwap.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          // Menampilkan daftar percakapan.
          return RefreshIndicator(
            onRefresh: _muatUlang,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: percakapan.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = percakapan[index];
                final lawanBicara = _namaLawanBicara(item);

                return Card(
                  color: Colors.white,
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ListTile(
                    onTap: () => _bukaChat(item),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    leading: CircleAvatar(
                      radius: 25,
                      backgroundColor: const Color(0xFFE2F1E5),
                      child: Text(
                        lawanBicara.isNotEmpty
                            ? lawanBicara[0].toUpperCase()
                            : '?',
                        style: const TextStyle(
                          color: Color(0xFF00804C),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      lawanBicara,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF001F3F),
                      ),
                    ),
                    subtitle: Text(
                      item.barangJudul,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: Color(0xFF00804C),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
