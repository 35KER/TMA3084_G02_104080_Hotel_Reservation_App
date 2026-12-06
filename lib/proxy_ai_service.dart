import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:hotel_reservation_app/ai_service.dart';

class ProxyAiService implements AiService {
  ProxyAiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _url = String.fromEnvironment('AI_PROXY_URL');

  @override
  Future<String> ask(String prompt) async {
    try {
      final res = await _client
          .post(
            Uri.parse(_url),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'prompt': prompt}),
          )
          .timeout(const Duration(seconds: 20));
      if (res.statusCode == 429) {
        throw RateLimitException();
      }
      if (res.statusCode != 200) {
        throw AiException('Server error.');
      }
      final data = jsonDecode(res.body);
      final text = (data['text'] ?? '').trim();
      if (text.isEmpty) {
        throw AiException('No answer.');
      }
      return text;
    } on TimeoutException {
      throw AiException('Timed out.');
    } on http.ClientException {
      throw AiException('No connection.');
    }
  }
}
