import 'package:flutter/material.dart';
import 'package:ecoswap_mobile/models/notification.dart';
import 'package:ecoswap_mobile/services/chat_service.dart';
import 'package:ecoswap_mobile/models/conversation.dart';
import 'package:ecoswap_mobile/screens/chat/chat_room_page.dart';
import 'package:ecoswap_mobile/screens/login.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  late Future<List<ChatNotification>> _futureNotifikasi;

  // Simpan ID notifikasi yang sudah dibaca
  final Set<int> _notifikasiDisembunyikan = {};

  @override
  void initState() {
    super.initState();
    _futureNotifikasi = ChatService.fetchNotifikasi();
  }

  // Mengambil ulang daftar notifikasi.
  Future<void> _muatNotifikasi() async {
    setState(() {
      _futureNotifikasi = ChatService.fetchNotifikasi();
    });

    await _futureNotifikasi;
  }

  // Menandai notifikasi sebagai sudah dibaca dan membuka ruang chat.
  Future<void> _bukaPercakapan(ChatNotification notifikasi) async {
    try {
      // Tandai notifikasi sebagai sudah dibaca.
      if (!notifikasi.sudahDibaca) {
        await ChatService.tandaiNotifikasiDibaca(notifikasi.id);

        if (!mounted) return;

        // Langsung sembunyikan notifikasi dari tampilan
        setState(() {
          _notifikasiDisembunyikan.add(notifikasi.id);
        });
      }

      // Ambil daftar percakapan.
      final daftarPercakapan = await ChatService.fetchPercakapan();

      // Cari percakapan yang sesuai dengan notifikasi.
      Conversation? percakapan;

      for (final item in daftarPercakapan) {
        if (item.id == notifikasi.percakapanId) {
          percakapan = item;
          break;
        }
      }

      if (!mounted) return;

      // Jika percakapan tidak ditemukan.
      if (percakapan == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Percakapan tidak ditemukan.')),
        );

        await _muatNotifikasi();
        return;
      }

      // Tentukan lawan bicara.
      final username = LoginPage.currentUsername;
      String lawanBicara;

      if (username == percakapan.pembeli) {
        lawanBicara = percakapan.penjual;
      } else {
        lawanBicara = percakapan.pembeli;
      }

      // Buka ruang chat.
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              ChatRoomPage(percakapan: percakapan!, lawanBicara: lawanBicara),
        ),
      );

      if (!mounted) return;

      await _muatNotifikasi();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuka percakapan: $e'),
          backgroundColor: Colors.red,
        ),
      );

      await _muatNotifikasi();
    }
  }

  // Mengubah waktu menjadi format jam dan menit.
  String _formatWaktu(DateTime waktu) {
    final waktuLokal = waktu.toLocal();

    final jam = waktuLokal.hour.toString().padLeft(2, '0');
    final menit = waktuLokal.minute.toString().padLeft(2, '0');

    return '$jam:$menit';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6EC),
      appBar: AppBar(
        title: const Text(
          'Notifikasi',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF001F3F),
        surfaceTintColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _muatNotifikasi,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: FutureBuilder<List<ChatNotification>>(
        future: _futureNotifikasi,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 48,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Gagal memuat notifikasi.',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text('${snapshot.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _muatNotifikasi,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final daftarNotifikasi = (snapshot.data ?? [])
              .where(
                (notifikasi) =>
                    !notifikasi.sudahDibaca &&
                    !_notifikasiDisembunyikan.contains(notifikasi.id),
              )
              .toList();

          if (daftarNotifikasi.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.notifications_none_rounded,
                    size: 56,
                    color: Color(0xFF00804C),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Belum Ada Notifikasi',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                      color: Color(0xFF001F3F),
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _muatNotifikasi,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: daftarNotifikasi.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final notifikasi = daftarNotifikasi[index];

                return Card(
                  color: notifikasi.sudahDibaca
                      ? Colors.white
                      : const Color(0xFFE2F1E5),
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ListTile(
                    onTap: () => _bukaPercakapan(notifikasi),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    leading: CircleAvatar(
                      radius: 25,
                      backgroundColor: const Color(0xFFE2F1E5),
                      child: ClipOval(
                        child: notifikasi.pengirimFotoProfil != null &&
                                notifikasi.pengirimFotoProfil!.isNotEmpty
                            ? Image.network(
                                notifikasi.pengirimFotoProfil!,
                                width: 50,
                                height: 50,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Center(
                                    child: Text(
                                      notifikasi.pengirim.isNotEmpty
                                          ? notifikasi.pengirim[0].toUpperCase()
                                          : '?',
                                      style: const TextStyle(
                                        color: Color(0xFF00804C),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  );
                                },
                              )
                            : Center(
                                child: Text(
                                  notifikasi.pengirim.isNotEmpty
                                      ? notifikasi.pengirim[0].toUpperCase()
                                      : '?',
                                  style: const TextStyle(
                                    color: Color(0xFF00804C),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                      ),
                    ),
                    title: Text(
                      notifikasi.pengirim,
                      style: TextStyle(
                        fontWeight: notifikasi.sudahDibaca
                            ? FontWeight.normal
                            : FontWeight.bold,
                        color: const Color(0xFF001F3F),
                      ),
                    ),
                    subtitle: Text(
                      notifikasi.isiPesan,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _formatWaktu(notifikasi.dibuatPada),
                          style: const TextStyle(fontSize: 11),
                        ),
                        if (!notifikasi.sudahDibaca)
                          const Icon(
                            Icons.circle,
                            color: Color(0xFF00804C),
                            size: 9,
                          ),
                      ],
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
