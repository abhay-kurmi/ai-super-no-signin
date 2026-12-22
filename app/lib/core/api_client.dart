import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

/// Real HTTP/SSE client communicating with AI SUPER FastAPI backend.
/// Sends anonymous X-Installation-Id — zero login tokens or secrets.
class AiSuperApiClient {
  AiSuperApiClient({
    required this.baseUrl,
    required this.installationId,
  });

  String baseUrl;
  String installationId;

  String get _api => '${baseUrl.replaceAll(RegExp(r'/+$'), '')}/api/v1';

  Map<String, String> _headers({String? adminKey}) {
    final h = <String, String>{
      'Content-Type': 'application/json',
      'X-Installation-Id': installationId,
    };
    if (adminKey != null && adminKey.isNotEmpty) {
      h['X-Admin-Key'] = adminKey;
    }
    return h;
  }

  Future<Map<String, dynamic>> checkHealth() async {
    final resp = await http
        .get(Uri.parse('$_api/health'), headers: _headers())
        .timeout(const Duration(seconds: 6));
    if (resp.statusCode != 200) {
      throw Exception('HTTP ${resp.statusCode}: ${resp.body}');
    }
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  Future<List<Map<String, dynamic>>> fetchModels() async {
    final resp = await http
        .get(Uri.parse('$_api/models'), headers: _headers())
        .timeout(const Duration(seconds: 8));
    if (resp.statusCode != 200) {
      throw Exception('HTTP ${resp.statusCode}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    return (data['models'] as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Stream<Map<String, dynamic>> streamCompletion({
    required String prompt,
    required String modelId,
    String systemPrompt = 'You are AI SUPER, a helpful, concise, accurate AI assistant.',
    List<Map<String, String>> history = const [],
    double temperature = 0.7,
  }) async* {
    final req = http.Request('POST', Uri.parse('$_api/ai/stream'));
    req.headers.addAll(_headers());
    req.body = jsonEncode({
      'prompt': prompt,
      'model_id': modelId,
      'system_prompt': systemPrompt,
      'history': history,
      'temperature': temperature,
    });
    final client = http.Client();
    try {
      final streamed = await client.send(req).timeout(const Duration(seconds: 30));
      if (streamed.statusCode != 200) {
        final body = await streamed.stream.bytesToString();
        yield {'type': 'error', 'message': 'HTTP ${streamed.statusCode}: $body'};
        return;
      }
      final lines = streamed.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter());
      await for (final line in lines) {
        if (!line.startsWith('data: ')) continue;
        final payload = line.substring(6).trim();
        if (payload == '[DONE]') break;
        try {
          yield jsonDecode(payload) as Map<String, dynamic>;
        } catch (_) {
          // ignore malformed SSE fragment
        }
      }
    } finally {
      client.close();
    }
  }

  Future<Map<String, dynamic>> runResearch({
    required String query,
    required String depth,
    required String modelId,
  }) async {
    final resp = await http
        .post(
          Uri.parse('$_api/ai/research'),
          headers: _headers(),
          body: jsonEncode({'query': query, 'depth': depth, 'model_id': modelId}),
        )
        .timeout(const Duration(seconds: 45));
    return _decodeOrThrow(resp);
  }

  Future<Map<String, dynamic>> executeAgent({
    required String agentId,
    required String task,
    required String modelId,
    required bool approvedSensitive,
  }) async {
    final resp = await http
        .post(
          Uri.parse('$_api/ai/agents/execute'),
          headers: _headers(),
          body: jsonEncode({
            'agent_id': agentId,
            'task': task,
            'model_id': modelId,
            'approved_sensitive': approvedSensitive,
          }),
        )
        .timeout(const Duration(seconds: 45));
    return _decodeOrThrow(resp);
  }

  Future<Map<String, dynamic>> generateImage({
    required String prompt,
    required String aspectRatio,
    required String resolution,
    required String style,
  }) async {
    final resp = await http
        .post(
          Uri.parse('$_api/ai/image/generate'),
          headers: _headers(),
          body: jsonEncode({
            'prompt': prompt,
            'aspect_ratio': aspectRatio,
            'resolution': resolution,
            'style': style,
          }),
        )
        .timeout(const Duration(seconds: 30));
    return _decodeOrThrow(resp);
  }

  Future<Map<String, dynamic>> createVoiceSession({
    required String voiceName,
    required String modelId,
    required bool vadEnabled,
  }) async {
    final resp = await http
        .post(
          Uri.parse('$_api/voice/sessions'),
          headers: _headers(),
          body: jsonEncode({
            'voice_name': voiceName,
            'model_id': modelId,
            'vad_enabled': vadEnabled,
          }),
        )
        .timeout(const Duration(seconds: 10));
    return _decodeOrThrow(resp);
  }

  Future<Map<String, dynamic>> fetchAdminAnalytics(String adminKey) async {
    final resp = await http
        .get(Uri.parse('$_api/admin/analytics'), headers: _headers(adminKey: adminKey))
        .timeout(const Duration(seconds: 8));
    return _decodeOrThrow(resp);
  }

  Future<Map<String, dynamic>> fetchAdminHealth(String adminKey) async {
    final resp = await http
        .get(Uri.parse('$_api/admin/health'), headers: _headers(adminKey: adminKey))
        .timeout(const Duration(seconds: 8));
    return _decodeOrThrow(resp);
  }

  Map<String, dynamic> _decodeOrThrow(http.Response resp) {
    final decoded = jsonDecode(resp.body);
    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return decoded as Map<String, dynamic>;
    }
    throw Exception(decoded is Map ? (decoded['detail']?.toString() ?? resp.body) : resp.body);
  }
}
