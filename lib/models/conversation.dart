class Conversation {
  final int id;
  final int barang;
  final String barangJudul;
  final String penjual;
  final String pembeli;
  final DateTime dibuatPada;
  final DateTime diperbaruiPada;

  const Conversation({
    required this.id,
    required this.barang,
    required this.barangJudul,
    required this.penjual,
    required this.pembeli,
    required this.dibuatPada,
    required this.diperbaruiPada,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) {
    return Conversation(
      id: json['id'] as int,
      barang: json['barang'] as int,
      barangJudul: json['barang_judul'] as String,
      penjual: json['penjual'] as String,
      pembeli: json['pembeli'] as String,
      dibuatPada: DateTime.parse(json['dibuat_pada'] as String),
      diperbaruiPada: DateTime.parse(json['diperbarui_pada'] as String),
    );
  }
}
