class ChatMessage {
  final int id;
  final String pengirim;
  final String isi;
  final DateTime dibuatPada;
  final DateTime? dibacaPada;
  final bool milikSaya;

  const ChatMessage({
    required this.id,
    required this.pengirim,
    required this.isi,
    required this.dibuatPada,
    this.dibacaPada,
    required this.milikSaya,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as int,
      pengirim: json['pengirim'] as String,
      isi: json['isi'] as String,
      dibuatPada: DateTime.parse(json['dibuat_pada'] as String),
      dibacaPada: json['dibaca_pada'] == null
          ? null
          : DateTime.parse(json['dibaca_pada'] as String),
      milikSaya: json['milik_saya'] as bool,
    );
  }
}
