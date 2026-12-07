import 'package:http/browser_client.dart';
import 'package:http/http.dart' as http;

// versi chrome: browser yang ngurus cookie, asal withCredentials nyala
http.Client buatClient() => BrowserClient()..withCredentials = true;