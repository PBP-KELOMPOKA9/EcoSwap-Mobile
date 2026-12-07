import 'package:flutter/material.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/models/barang.dart';

// badge kecil "Jual" (navy) atau "Donasi" (hijau)
class TipeBadge extends StatelessWidget {
  final String tipe;
  final String label;
  const TipeBadge({super.key, required this.tipe, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: tipe == 'donasi' ? EcoColors.green : EcoColors.navy,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// foto barang, kalau kosong / gagal dimuat tampilkan kotak abu dengan ikon kamera
class FotoBarangBox extends StatelessWidget {
  final String? url;
  final double height;
  final BorderRadius borderRadius;
  const FotoBarangBox({
    super.key,
    required this.url,
    required this.height,
    this.borderRadius = BorderRadius.zero,
  });

  Widget _placeholder() => Container(
        height: height,
        color: EcoColors.photo,
        alignment: Alignment.center,
        child: const Icon(Icons.photo_camera_outlined, color: Color(0xFF9AA77A)),
      );

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: url == null
          ? _placeholder()
          : Image.network(
              url!,
              height: height,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stack) => _placeholder(),
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : _placeholder(),
            ),
    );
  }
}

// kartu barang di grid katalog & wishlist
class BarangCard extends StatelessWidget {
  final Barang barang;
  final VoidCallback onTap;
  final VoidCallback onToggleWishlist;

  const BarangCard({
    super.key,
    required this.barang,
    required this.onTap,
    required this.onToggleWishlist,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: EcoColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  FotoBarangBox(url: barang.fotoUtama, height: 118),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: TipeBadge(tipe: barang.tipe, label: barang.tipeLabel),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Material(
                      color: Colors.white,
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: barang.diWishlist
                            ? 'Hapus dari wishlist'
                            : 'Simpan ke wishlist',
                        visualDensity: VisualDensity.compact,
                        iconSize: 18,
                        onPressed: onToggleWishlist,
                        icon: Icon(
                          barang.diWishlist
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: barang.diWishlist
                              ? const Color(0xFFE05252)
                              : EcoColors.navy,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        barang.judul,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: EcoColors.navy,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        barang.kategoriLabel,
                        style: const TextStyle(fontSize: 11, color: EcoColors.muted),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        barang.hargaLabel,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: EcoColors.green,
                        ),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: EcoColors.soft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              barang.kondisiLabel,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: EcoColors.softText,
                              ),
                            ),
                          ),
                          if (barang.lokasi != null) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.place_outlined,
                                size: 12, color: EcoColors.muted),
                            Expanded(
                              child: Text(
                                barang.lokasi!.namaTempat,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: EcoColors.muted,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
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