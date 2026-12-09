import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:ecoswap_mobile/config/api_config.dart';
import 'package:ecoswap_mobile/models/conversation.dart';
import 'package:ecoswap_mobile/models/message.dart';
import 'package:ecoswap_mobile/models/notification.dart';

class ChatService {
  // Menyimpan token autentikasi chat selama aplikasi berjalan.
  static String? _token;

  // Meminta token dari backend Django setelah login session berhasil.
  static Future<void> ambilToken(String username, String password) async {
    final response = await http.post(
      Uri.parse(ApiConfig.url('/chat/api/auth/token/')),
      headers: {
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'username': username,
        'password': password,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      _token = data['token'] as String;
    } else {
      throw Exception('Gagal mendapatkan token chat: ${response.body}');
    }
  }

  // Memastikan token tersedia sebelum mengakses API chat.
  static Map<String, String> get _headers {
    if (_token == null) {
      throw Exception('Token chat belum tersedia. Silakan login kembali.');
    }

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Token $_token',
    };
  }

  // Mengambil daftar percakapan pengguna.
  static Future<List<Conversation>> fetchPercakapan() async {
    final response = await http.get(
      Uri.parse(ApiConfig.url('/chat/api/')),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List<dynamic> daftar = data['percakapan'];

      return daftar.map((item) => Conversation.fromJson(item)).toList();
    } else {
      throw Exception('Gagal mengambil percakapan: ${response.body}');
    }
  }

  // Memulai percakapan baru atau mengambil percakapan yang sudah ada.
  static Future<Conversation> mulaiPercakapan(int barangId) async {
    final response = await http.post(
      Uri.parse(ApiConfig.url('/chat/api/barang/$barangId/')),
      headers: _headers,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      return Conversation.fromJson(data);
    } else {
      throw Exception('Gagal memulai percakapan: ${response.body}');
    }
  }

  // Mengambil pesan dari suatu percakapan.
  static Future<List<ChatMessage>> fetchPesan(int percakapanId) async {
    final response = await http.get(
      Uri.parse(ApiConfig.url('/chat/api/$percakapanId/pesan/')),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List<dynamic> daftar = data['pesan'];

      return daftar.map((item) => ChatMessage.fromJson(item)).toList();
    } else {
      throw Exception('Gagal mengambil pesan: ${response.body}');
    }
  }

  // Mengirim pesan baru.
  static Future<ChatMessage> kirimPesan(
    int percakapanId,
    String isi,
  ) async {
    final response = await http.post(
      Uri.parse(ApiConfig.url('/chat/api/$percakapanId/pesan/')),
      headers: _headers,
      body: jsonEncode({
        'isi': isi,
      }),
    );

    if (response.statusCode == 201) {
      final data = jsonDecode(response.body);
      return ChatMessage.fromJson(data);
    } else {
      throw Exception('Gagal mengirim pesan: ${response.body}');
    }
  }

  // Mengambil daftar notifikasi pengguna.
  static Future<List<ChatNotification>> fetchNotifikasi() async {
    final response = await http.get(
      Uri.parse(ApiConfig.url('/chat/api/notifikasi/')),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List<dynamic> daftar = data['notifikasi'];

      return daftar.map((item) => ChatNotification.fromJson(item)).toList();
    } else {
      throw Exception('Gagal mengambil notifikasi: ${response.body}');
    }
  }

  // Menandai notifikasi sebagai sudah dibaca.
  static Future<void> tandaiNotifikasiDibaca(int notifikasiId) async {
    final response = await http.patch(
      Uri.parse(
        ApiConfig.url('/chat/api/notifikasi/$notifikasiId/dibaca/'),
      ),
      headers: _headers,
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal memperbarui notifikasi: ${response.body}');
    }
  }

  // Logout dari autentikasi token chat.
  static Future<void> logout() async {
    if (_token == null) {
      return;
    }

    final response = await http.post(
      Uri.parse(ApiConfig.url('/chat/api/auth/logout/')),
      headers: _headers,
    );

    if (response.statusCode == 204 || response.statusCode == 200) {
      _token = null;
    } else {
      throw Exception('Gagal logout chat: ${response.body}');
    }
  }
}
