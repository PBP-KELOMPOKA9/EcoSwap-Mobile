import 'package:flutter/material.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';

enum KeadaanLangkah { selesai, sekarang, nanti, gagal }

// satu baris langkah di timeline status (bulatan + judul + keterangan)
class LangkahStatus extends StatelessWidget {
  final String judul;
  final String sub;
  final KeadaanLangkah keadaan;
  final bool terakhir;

  const LangkahStatus({
    super.key,
    required this.judul,
    required this.sub,
    required this.keadaan,
    this.terakhir = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color warnaBulat = switch (keadaan) {
      KeadaanLangkah.selesai => EcoColors.green,
      KeadaanLangkah.sekarang => EcoColors.navy,
      KeadaanLangkah.gagal => const Color(0xFFC62828),
      KeadaanLangkah.nanti => const Color(0xFFC9CFBF),
    };
    final Widget? ikon = switch (keadaan) {
      KeadaanLangkah.selesai => const Icon(Icons.check_rounded, size: 15, color: Colors.white),
      KeadaanLangkah.gagal => const Icon(Icons.close_rounded, size: 15, color: Colors.white),
      _ => null,
    };
    final redup = keadaan == KeadaanLangkah.nanti;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(color: warnaBulat, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: ikon,
              ),
              if (!terakhir)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    color: keadaan == KeadaanLangkah.selesai
                        ? EcoColors.green.withValues(alpha: 0.35)
                        : EcoColors.border,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: terakhir ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(judul,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: redup ? EcoColors.muted : EcoColors.navy,
                      )),
                  const SizedBox(height: 1),
                  Text(sub, style: const TextStyle(fontSize: 11, color: EcoColors.muted)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}