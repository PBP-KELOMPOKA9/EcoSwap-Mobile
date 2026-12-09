
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ecoswap_mobile/models/conversation.dart';
import 'package:ecoswap_mobile/models/message.dart';
import 'package:ecoswap_mobile/services/chat_service.dart';

class ChatRoomPage extends StatefulWidget {
  final Conversation percakapan;
  final String lawanBicara;

  const ChatRoomPage({
    super.key,
    required this.percakapan,
    required this.lawanBicara,
  });

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final TextEditingController _pesanController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<ChatMessage> _daftarPesan = [];

  Timer? _timerPolling;

  bool _sedangMemuatAwal = true;
  bool _sedangMemuatPesan = false;
  bool _sedangMengirim = false;

  Object? _errorMemuat;

  @override
  void initState() {
    super.initState();

    // Ambil pesan ketika halaman pertama kali dibuka.
    _muatPesan(paksaScroll: true);

    // Periksa pesan baru setiap 2 detik.
    _timerPolling = Timer.periodic(
      const Duration(seconds: 2),
      (_) {
        _muatPesan();
      },
    );
  }

  @override
  void dispose() {
    // Hentikan polling ketika halaman chat ditutup.
    _timerPolling?.cancel();

    _pesanController.dispose();
    _scrollController.dispose();

    super.dispose();
  }

  // Memeriksa apakah pengguna sedang berada di bagian bawah chat.
  bool _beradaDiBawah() {
    if (!_scrollController.hasClients) {
      return true;
    }

    final posisi = _scrollController.position;

    return posisi.maxScrollExtent - posisi.pixels <= 120;
  }

  // Mengarahkan tampilan ke pesan paling baru.
  void _scrollKeBawah({bool animasi = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) {
        return;
      }

      final posisiBawah =
          _scrollController.position.maxScrollExtent;

      if (animasi) {
        _scrollController.animateTo(
          posisiBawah,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      } else {
        _scrollController.jumpTo(posisiBawah);
      }
    });
  }

  // Memuat pesan dari backend.
  Future<void> _muatPesan({bool paksaScroll = false}) async {
    // Mencegah permintaan yang bertumpuk.
    if (_sedangMemuatPesan) {
      return;
    }

    // Simpan posisi pengguna sebelum pesan diperbarui.
    final sebelumnyaDiBawah = _beradaDiBawah();

    _sedangMemuatPesan = true;

    try {
      final pesanTerbaru = await ChatService.fetchPesan(
        widget.percakapan.id,
      );

      if (!mounted) return;

      // Periksa apakah ada pesan baru atau perubahan daftar pesan.
      final adaPerubahan =
          pesanTerbaru.length != _daftarPesan.length ||
          List.generate(
            pesanTerbaru.length,
            (index) => pesanTerbaru[index].id,
          ).join(',') !=
          List.generate(
            _daftarPesan.length,
            (index) => _daftarPesan[index].id,
          ).join(',');

      setState(() {
        _daftarPesan = pesanTerbaru;
        _errorMemuat = null;
        _sedangMemuatAwal = false;
      });

      // Scroll hanya jika diminta atau pengguna sebelumnya
      // memang sedang membaca bagian paling bawah.
      if (paksaScroll || (adaPerubahan && sebelumnyaDiBawah)) {
        _scrollKeBawah(animasi: !paksaScroll);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMemuat = e;
        _sedangMemuatAwal = false;
      });
    } finally {
      _sedangMemuatPesan = false;
    }
  }

  // Mengirim pesan ke backend.
  Future<void> _kirimPesan() async {
    final isi = _pesanController.text.trim();

    if (isi.isEmpty || _sedangMengirim) {
      return;
    }

    if (isi.length > 2000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pesan maksimal 2000 karakter.'),
        ),
      );
      return;
    }

    setState(() {
      _sedangMengirim = true;
    });

    try {
      await ChatService.kirimPesan(
        widget.percakapan.id,
        isi,
      );

      if (!mounted) return;

      _pesanController.clear();

      // Ambil ulang pesan dan langsung tampilkan pesan terbaru.
      await _muatPesan(paksaScroll: true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengirim pesan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _sedangMengirim = false;
        });
      }
    }
  }

  // Mengubah waktu pesan menjadi format jam dan menit.
  String _formatWaktu(DateTime waktu) {
    final waktuLokal = waktu.toLocal();

    final jam = waktuLokal.hour.toString().padLeft(2, '0');
    final menit = waktuLokal.minute.toString().padLeft(2, '0');

    return '$jam:$menit';
  }

  // Membuat tampilan gelembung pesan.
  Widget _bubblePesan(ChatMessage pesan) {
    final milikSaya = pesan.milikSaya;

    return Align(
      alignment:
          milikSaya ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        margin: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 5,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: milikSaya
              ? const Color(0xFF00804C)
              : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(milikSaya ? 16 : 4),
            bottomRight: Radius.circular(milikSaya ? 4 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              pesan.isi,
              style: TextStyle(
                color: milikSaya
                    ? Colors.white
                    : const Color(0xFF001F3F),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              _formatWaktu(pesan.dibuatPada),
              style: TextStyle(
                fontSize: 10,
                color: milikSaya
                    ? Colors.white70
                    : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6EC),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.lawanBicara,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              widget.percakapan.barangJudul,
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF001F3F),
        surfaceTintColor: Colors.white,
      ),
      body: Column(
        children: [
          Expanded(
            child: _sedangMemuatAwal
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : _errorMemuat != null && _daftarPesan.isEmpty
                    ? Center(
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
                                'Gagal memuat pesan.',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '$_errorMemuat',
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: () => _muatPesan(
                                  paksaScroll: true,
                                ),
                                child: const Text('Coba Lagi'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () => _muatPesan(
                          paksaScroll: true,
                        ),
                        child: _daftarPesan.isEmpty
                            ? ListView(
                                controller: _scrollController,
                                physics:
                                    const AlwaysScrollableScrollPhysics(),
                                children: [
                                  SizedBox(
                                    height:
                                        MediaQuery.of(context).size.height *
                                            0.6,
                                    child: const Center(
                                      child: Text(
                                        'Belum ada pesan. Mulai percakapan sekarang!',
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                controller: _scrollController,
                                physics:
                                    const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                itemCount: _daftarPesan.length,
                                itemBuilder: (context, index) {
                                  return _bubblePesan(
                                    _daftarPesan[index],
                                  );
                                },
                              ),
                      ),
          ),

          // Bagian untuk mengetik dan mengirim pesan.
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(
                  color: Color(0xFFE5E5E5),
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _pesanController,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 2000,
                      decoration: InputDecoration(
                        hintText: 'Tulis pesan...',
                        counterText: '',
                        filled: true,
                        fillColor: const Color(0xFFF5F6EC),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (_) => _kirimPesan(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed:
                        _sedangMengirim ? null : _kirimPesan,
                    icon: _sedangMengirim
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.send_rounded),
                    color: const Color(0xFF00804C),
                    tooltip: 'Kirim pesan',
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
