class ChatNotification {
  final int id;
  final int percakapanId;
  final String pengirim;
  final String isiPesan;
  final DateTime dibuatPada;
  final bool sudahDibaca;
  final String? pengirimFotoProfil;

  const ChatNotification({
    required this.id,
    required this.percakapanId,
    required this.pengirim,
    required this.isiPesan,
    required this.dibuatPada,
    required this.sudahDibaca,
    this.pengirimFotoProfil,
  });

  factory ChatNotification.fromJson(Map<String, dynamic> json) {
    return ChatNotification(
      id: json['id'] as int,
      percakapanId: json['percakapan_id'] as int,
      pengirim: json['pengirim'] as String,
      isiPesan: json['isi_pesan'] as String,
      dibuatPada: DateTime.parse(json['dibuat_pada'] as String),
      sudahDibaca: json['sudah_dibaca'] as bool,
      pengirimFotoProfil: json['pengirim_foto_profil'] as String?,
    );
  }
}
