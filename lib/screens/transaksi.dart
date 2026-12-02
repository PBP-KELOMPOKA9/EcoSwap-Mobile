import 'package:flutter/material.dart';
import 'package:ecoswap_mobile/widgets/left_drawer.dart';

// pakai statefulwidget karena daftar transaksi bisa berubah saat terima/tolak/batalkan
class TransaksiPage extends StatefulWidget {
  final int initialTab;

  const TransaksiPage({super.key, this.initialTab = 0});

  @override
  State<TransaksiPage> createState() => _TransaksiPageState();
}

class _TransaksiPageState extends State<TransaksiPage> {
  // daftar permintaan masuk (dimulai kosong, nanti diisi data asli dari api django)
  final List<Map<String, String>> _permintaanMasuk = [];

  // daftar pengajuan aktif (dimulai kosong, nanti diisi data asli dari api django)
  final List<Map<String, String>> _pengajuanAktif = [];

  // daftar riwayat transaksi (dimulai kosong, nanti diisi data asli dari api django)
  final List<Map<String, String>> _riwayatTransaksi = [];

  // fungsi buat nerima atau nolak permintaan masuk lalu pindahin ke riwayat
  void _prosesPermintaanMasuk(int index, bool diterima) {
    final item = _permintaanMasuk[index];
    setState(() {
      _permintaanMasuk.removeAt(index);
      _riwayatTransaksi.insert(0, {
        'barang': item['barang'] ?? '-',
        'partner': item['pengaju'] ?? '-',
        'tipe': item['tipe'] ?? '-',
        'tanggal': 'Hari ini',
        'status': diterima ? 'Diterima' : 'Ditolak',
      });
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          diterima
              ? 'Permintaan untuk "${item['barang']}" diterima!'
              : 'Permintaan untuk "${item['barang']}" ditolak.',
        ),
        backgroundColor: diterima ? const Color(0xFF00804C) : Colors.red,
      ),
    );
  }

  // fungsi buat batalin pengajuan aktif
  void _batalkanPengajuan(int index) {
    final item = _pengajuanAktif[index];
    setState(() {
      _pengajuanAktif.removeAt(index);
      _riwayatTransaksi.insert(0, {
        'barang': item['barang'] ?? '-',
        'partner': item['pemilik'] ?? '-',
        'tipe': item['tipe'] ?? '-',
        'tanggal': 'Hari ini',
        'status': 'Dibatalkan',
      });
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Pengajuan "${item['barang']}" dibatalkan.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialTab,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F6EC), // background krem ecoswap
        drawer: const LeftDrawer(),
        appBar: AppBar(
          title: const Text(
            'Manajemen Transaksi',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF001F3F),
            ),
          ),
          backgroundColor: const Color(0xFFDCEAC9),
          foregroundColor: const Color(0xFF001F3F),
          elevation: 0,
          bottom: const TabBar(
            labelColor: Color(0xFF00804C),
            unselectedLabelColor: Colors.black54,
            indicatorColor: Color(0xFF00804C),
            indicatorWeight: 3,
            labelStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            tabs: [
              Tab(text: 'Masuk'),
              Tab(text: 'Pengajuan'),
              Tab(text: 'Riwayat'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildTabPermintaanMasuk(),
            _buildTabPengajuanAktif(),
            _buildTabRiwayat(),
          ],
        ),
      ),
    );
  }

  // tab 1: daftar permintaan masuk dari orang lain
  Widget _buildTabPermintaanMasuk() {
    if (_permintaanMasuk.isEmpty) {
      return _buildEmptyState('Belum ada permintaan masuk saat ini.');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _permintaanMasuk.length,
      itemBuilder: (context, index) {
        final item = _permintaanMasuk[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildBadge(item['tipe'] ?? '', const Color(0xFF00804C)),
                  _buildBadge(item['status'] ?? '', const Color(0xFFF59E0B)),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                item['barang'] ?? '',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF001F3F),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Dari: ${item['pengaju']} • ${item['domisili']}',
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F6EC),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '"${item['catatan']}"',
                  style: const TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: Color(0xFF1F2937),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // tombol aksi tolak dan terima
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _prosesPermintaanMasuk(index, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Tolak'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _prosesPermintaanMasuk(index, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00804C),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Terima'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // tab 2: daftar pengajuan yang kita kirim
  Widget _buildTabPengajuanAktif() {
    if (_pengajuanAktif.isEmpty) {
      return _buildEmptyState('Kamu belum punya pengajuan aktif.');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _pengajuanAktif.length,
      itemBuilder: (context, index) {
        final item = _pengajuanAktif[index];
        final isDisetujui = item['status'] == 'Disetujui';
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildBadge(item['tipe'] ?? '', const Color(0xFF001F3F)),
                  _buildBadge(
                    item['status'] ?? '',
                    isDisetujui
                        ? const Color(0xFF00804C)
                        : const Color(0xFFF59E0B),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                item['barang'] ?? '',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF001F3F),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Pemilik: ${item['pemilik']} • ${item['domisili']}',
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _batalkanPengajuan(index),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Batalkan'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'WhatsApp ${item['pemilik']}: ${item['wa']}',
                            ),
                            backgroundColor: const Color(0xFF001F3F),
                          ),
                        );
                      },
                      icon: const Icon(Icons.chat_outlined, size: 16),
                      label: const Text('Hubungi WA'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF001F3F),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // tab 3: riwayat transaksi yang sudah selesai/ditolak/dibatalkan
  Widget _buildTabRiwayat() {
    if (_riwayatTransaksi.isEmpty) {
      return _buildEmptyState('Belum ada riwayat transaksi.');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _riwayatTransaksi.length,
      itemBuilder: (context, index) {
        final item = _riwayatTransaksi[index];
        final status = item['status'] ?? '';
        final statusColor = (status == 'Selesai' || status == 'Diterima')
            ? const Color(0xFF00804C)
            : (status == 'Ditolak' ? Colors.red : Colors.grey);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['barang'] ?? '',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF001F3F),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Dengan ${item['partner']} • ${item['tanggal']}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              _buildBadge(status, statusColor),
            ],
          ),
        );
      },
    );
  }

  // cetakan badge status kecil warna-warni
  Widget _buildBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // tampilan kalau daftar transaksi kosong
  Widget _buildEmptyState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            size: 54,
            color: Colors.grey,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: const TextStyle(fontSize: 14, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
