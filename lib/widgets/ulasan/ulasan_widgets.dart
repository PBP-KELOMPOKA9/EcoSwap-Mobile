import 'package:flutter/material.dart';
import 'package:ecoswap_mobile/config/eco_colors.dart';
import 'package:ecoswap_mobile/models/ulasan.dart';

class RingkasanRatingCard extends StatelessWidget {
  final UlasanSummary summary;
  const RingkasanRatingCard({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: EcoColors.border),
      ),
      child: Row(
        children: [
          // Skor rata-rata di kiri
          SizedBox(
            width: 105,
            child: Column(
              children: [
                Text(
                  summary.rataRata.toStringAsFixed(1).replaceAll('.', ','),
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    color: EcoColors.navy,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (i) {
                    final star = i + 1;
                    final icon = summary.rataRata >= star
                        ? Icons.star_rounded
                        : (summary.rataRata >= star - 0.5
                              ? Icons.star_half_rounded
                              : Icons.star_border_rounded);
                    return Icon(icon, size: 16, color: const Color(0xFFF59E0B));
                  }),
                ),
                const SizedBox(height: 4),
                Text(
                  '${summary.totalUlasan} ulasan',
                  style: const TextStyle(fontSize: 12, color: EcoColors.muted),
                ),
              ],
            ),
          ),
          Container(
            width: 1,
            height: 82,
            margin: const EdgeInsets.symmetric(horizontal: 14),
            color: EcoColors.border,
          ),
          // Bar distribusi bintang 5..1 di kanan
          Expanded(
            child: Column(
              children: [
                for (int bintang = 5; bintang >= 1; bintang--)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        Text(
                          '$bintang',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: EcoColors.navy,
                          ),
                        ),
                        const SizedBox(width: 3),
                        const Icon(
                          Icons.star_rounded,
                          size: 12,
                          color: Color(0xFFF59E0B),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: summary.totalUlasan == 0
                                  ? 0
                                  : (summary.bintangStats[bintang] ?? 0) /
                                        summary.totalUlasan,
                              minHeight: 6,
                              backgroundColor: EcoColors.cream,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                EcoColors.green,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 22,
                          child: Text(
                            '${summary.bintangStats[bintang] ?? 0}',
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 11,
                              color: EcoColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class UlasanCard extends StatelessWidget {
  final Ulasan ulasan;
  final bool tampilkanNamaBarang;
  final VoidCallback onToggleLike;
  final VoidCallback? onEdit;
  final VoidCallback? onHapus;

  const UlasanCard({
    super.key,
    required this.ulasan,
    this.tampilkanNamaBarang = false,
    required this.onToggleLike,
    this.onEdit,
    this.onHapus,
  });

  void _lihatFotoPenuh(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            InteractiveViewer(
              child: Image.network(
                url,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const SizedBox(
                  height: 200,
                  child: Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white54,
                      size: 48,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                style: IconButton.styleFrom(backgroundColor: Colors.black54),
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inisial = ulasan.username.isNotEmpty
        ? ulasan.username[0].toUpperCase()
        : '?';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: EcoColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: avatar, username, tanggal, dan menu pemilik
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: EcoColors.sage,
                child: Text(
                  inisial,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: EcoColors.navy,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ulasan.username,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: EcoColors.navy,
                      ),
                    ),
                    Text(
                      ulasan.tanggalLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        color: EcoColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (ulasan.isOwner && (onEdit != null || onHapus != null))
                PopupMenuButton<String>(
                  icon: const Icon(
                    Icons.more_vert,
                    size: 20,
                    color: EcoColors.muted,
                  ),
                  onSelected: (val) {
                    if (val == 'edit') onEdit?.call();
                    if (val == 'hapus') onHapus?.call();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('Edit Ulasan'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'hapus',
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: Colors.red,
                          ),
                          SizedBox(width: 8),
                          Text('Hapus', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),

          if (tampilkanNamaBarang && ulasan.barangJudul.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: EcoColors.soft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                ulasan.barangJudul,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: EcoColors.softText,
                ),
              ),
            ),
          ],

          const SizedBox(height: 8),
          // Deretan bintang rating
          Row(
            children: List.generate(
              5,
              (i) => Icon(
                i < ulasan.rating
                    ? Icons.star_rounded
                    : Icons.star_border_rounded,
                size: 18,
                color: const Color(0xFFF59E0B),
              ),
            ),
          ),

          if (ulasan.komentar.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              ulasan.komentar,
              style: const TextStyle(
                fontSize: 13,
                height: 1.45,
                color: Color(0xFF3E4757),
              ),
            ),
          ],

          if (ulasan.fotoTerlampir.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 76,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: ulasan.fotoTerlampir.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final foto = ulasan.fotoTerlampir[i];
                  return GestureDetector(
                    onTap: () => _lihatFotoPenuh(context, foto.fullUrl),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        foto.fullUrl,
                        width: 76,
                        height: 76,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 76,
                          height: 76,
                          color: EcoColors.photo,
                          child: const Icon(
                            Icons.broken_image_outlined,
                            color: EcoColors.muted,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],

          const SizedBox(height: 10),
          // Tombol "Membantu" (toggle like)
          InkWell(
            onTap: onToggleLike,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: ulasan.isLiked ? EcoColors.soft : EcoColors.cream,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: ulasan.isLiked ? EcoColors.green : EcoColors.border,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    ulasan.isLiked
                        ? Icons.thumb_up_rounded
                        : Icons.thumb_up_outlined,
                    size: 14,
                    color: ulasan.isLiked ? EcoColors.green : EcoColors.muted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    ulasan.totalLikes > 0
                        ? 'Membantu (${ulasan.totalLikes})'
                        : 'Membantu',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: ulasan.isLiked ? EcoColors.green : EcoColors.muted,
                    ),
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
