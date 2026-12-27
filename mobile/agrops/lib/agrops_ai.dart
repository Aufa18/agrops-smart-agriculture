// Identifikasi AI fleksibel: Pl@ntNet lokal (khusus tanaman), endpoint
// kustom kompatibel OpenAI (provider mana pun: OpenAI, OpenRouter,
// Groq, Ollama/LM Studio lokal, dll), atau Server AGROPS (FastAPI)
// yang menyimpan API key provider di server. Logika murni di file ini
// diuji unit test; UI-nya di main.dart (Profil + layar identifikasi).

import 'dart:convert';

import 'package:http/http.dart' as http;

class AiCandidate {
  const AiCandidate(this.name, this.latin, this.score);
  final String name, latin;
  final double score; // 0..1
}

enum AiProviderMode { plantnet, custom, server }

/// Pilihan provider di Server AGROPS (nilai yang dikirim ke server).
const agropsServerProviders = ['auto', 'plantnet', 'openai_compatible'];

String agropsServerProviderLabel(String provider) => switch (provider) {
  'auto' => 'Otomatis',
  'plantnet' => 'Pl@ntNet',
  'openai_compatible' => 'OpenAI-compatible',
  _ => provider,
};

/// Pengaturan provider AI, disimpan lokal di perangkat (tidak pernah
/// disinkronkan ke Supabase, terutama API key-nya). Mode server hanya
/// menyimpan Base URL + pilihan provider/model — API key provider ada
/// di server, HP tidak menyimpannya.
class AiProviderSettings {
  const AiProviderSettings({
    this.mode = AiProviderMode.plantnet,
    this.baseUrl = '',
    this.customApiKey = '',
    this.model = '',
    this.serverBaseUrl = '',
    this.serverProvider = 'auto',
    this.serverModel = '',
  });

  final AiProviderMode mode;

  /// Base URL endpoint kompatibel OpenAI, mis. https://api.openai.com/v1
  final String baseUrl;

  /// Boleh kosong untuk endpoint lokal tanpa auth.
  final String customApiKey;

  /// Nama model terpilih, mis. dari daftar GET /models.
  final String model;

  /// Base URL Server AGROPS (FastAPI), mis. http://192.168.1.10:8000
  /// (tanpa path /v1 — path itu ditambah aplikasi).
  final String serverBaseUrl;

  /// 'auto' | 'plantnet' | 'openai_compatible'.
  final String serverProvider;

  /// Model di server; kosong = model default server.
  final String serverModel;

  bool get customReady =>
      mode == AiProviderMode.custom &&
      normalizeBaseUrl(baseUrl).isNotEmpty &&
      model.trim().isNotEmpty;

  bool get serverReady =>
      mode == AiProviderMode.server &&
      normalizeAgropsServerBaseUrl(serverBaseUrl).isNotEmpty;

  AiProviderSettings copyWith({
    AiProviderMode? mode,
    String? baseUrl,
    String? customApiKey,
    String? model,
    String? serverBaseUrl,
    String? serverProvider,
    String? serverModel,
  }) => AiProviderSettings(
    mode: mode ?? this.mode,
    baseUrl: baseUrl ?? this.baseUrl,
    customApiKey: customApiKey ?? this.customApiKey,
    model: model ?? this.model,
    serverBaseUrl: serverBaseUrl ?? this.serverBaseUrl,
    serverProvider: serverProvider ?? this.serverProvider,
    serverModel: serverModel ?? this.serverModel,
  );

  Map<String, dynamic> toJson() => {
    'mode': mode.name,
    'baseUrl': baseUrl,
    'customApiKey': customApiKey,
    'model': model,
    'serverBaseUrl': serverBaseUrl,
    'serverProvider': serverProvider,
    'serverModel': serverModel,
  };

  factory AiProviderSettings.fromJson(Map<String, dynamic>? j) {
    if (j == null) return const AiProviderSettings();
    String str(String key) {
      final v = j[key];
      return v is String ? v : '';
    }

    final provider = str('serverProvider');
    return AiProviderSettings(
      // JSON lama (sebelum mode server) tidak punya field server*:
      // mode lama tetap terbaca, field server memakai default.
      mode: switch (j['mode']) {
        'custom' => AiProviderMode.custom,
        'server' => AiProviderMode.server,
        _ => AiProviderMode.plantnet,
      },
      baseUrl: str('baseUrl'),
      customApiKey: str('customApiKey'),
      model: str('model'),
      serverBaseUrl: str('serverBaseUrl'),
      serverProvider: agropsServerProviders.contains(provider)
          ? provider
          : 'auto',
      serverModel: str('serverModel'),
    );
  }
}

/// Rapikan base URL yang diketik pengguna: buang spasi dan garis miring
/// di akhir, tambahkan skema bila belum ada (http untuk alamat lokal,
/// https selain itu). Path seperti /v1 TIDAK ditambah/diubah — apa yang
/// pengguna berikan dipakai apa adanya.
String normalizeBaseUrl(String raw) {
  var s = raw.trim();
  if (s.isEmpty) return '';
  while (s.endsWith('/')) {
    s = s.substring(0, s.length - 1);
  }
  if (!s.contains('://')) {
    final host = s.split('/').first.split(':').first.toLowerCase();
    final isLocal =
        host == 'localhost' ||
        host == '127.0.0.1' ||
        host.startsWith('192.168.') ||
        host.startsWith('10.') ||
        host.endsWith('.local');
    s = '${isLocal ? 'http' : 'https'}://$s';
  }
  return s;
}

/// Parse respons GET /models gaya OpenAI: {"data":[{"id":...}]}.
/// Toleran terhadap varian kecil: {"models":[...]} , daftar polos,
/// entri string, atau field "name" sebagai pengganti "id".
List<String> parseModelsResponse(Object? decoded) {
  final List<dynamic> items;
  if (decoded is Map) {
    final data = decoded['data'] ?? decoded['models'];
    if (data is! List) return const [];
    items = data;
  } else if (decoded is List) {
    items = decoded;
  } else {
    return const [];
  }
  final seen = <String>{};
  final out = <String>[];
  for (final e in items) {
    String? id;
    if (e is String) {
      id = e;
    } else if (e is Map) {
      id = (e['id'] as String?) ?? (e['name'] as String?);
    }
    id = id?.trim();
    if (id != null && id.isNotEmpty && seen.add(id)) out.add(id);
  }
  return out;
}

Map<String, String> _authHeaders(String apiKey) => {
  'Content-Type': 'application/json',
  if (apiKey.trim().isNotEmpty) 'Authorization': 'Bearer ${apiKey.trim()}',
};

String _httpErrorId(int status, String body) {
  var detail = '';
  try {
    final j = jsonDecode(body);
    if (j is Map) {
      final err = j['error'];
      if (err is Map && err['message'] is String) {
        detail = ': ${err['message']}';
      } else if (err is String) {
        detail = ': $err';
      }
    }
  } catch (_) {}
  return 'Server menjawab HTTP $status$detail';
}

/// Tes endpoint + ambil daftar model: GET {baseUrl}/models.
/// Melempar Exception berbahasa Indonesia (tanpa membocorkan API key).
Future<List<String>> fetchProviderModels(
  String baseUrl,
  String apiKey, {
  http.Client? client,
}) async {
  final base = normalizeBaseUrl(baseUrl);
  if (base.isEmpty) throw Exception('Base URL belum diisi.');
  final uri = Uri.tryParse('$base/models');
  if (uri == null || !uri.hasScheme) {
    throw Exception('Base URL tidak valid: $baseUrl');
  }
  final http.Response res;
  try {
    res = await (client ?? http.Client())
        .get(uri, headers: _authHeaders(apiKey))
        .timeout(const Duration(seconds: 30));
  } on Exception catch (e) {
    throw Exception(
      'Tidak bisa menjangkau $base (${e.toString().replaceAll('Exception: ', '')}). '
      'Periksa base URL, jaringan, dan apakah server provider berjalan.',
    );
  }
  if (res.statusCode != 200) {
    throw Exception(
      '${_httpErrorId(res.statusCode, res.body)}. '
      'Periksa base URL dan API key.',
    );
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(res.body);
  } catch (_) {
    throw Exception(
      'Respons /models bukan JSON yang valid. '
      'Pastikan endpoint kompatibel OpenAI.',
    );
  }
  final models = parseModelsResponse(decoded);
  if (models.isEmpty) {
    throw Exception(
      'Endpoint menjawab, tetapi daftar model kosong/tidak dikenali. '
      'Kamu tetap bisa mengetik nama model manual.',
    );
  }
  return models;
}

class AiIdentificationResult {
  const AiIdentificationResult(this.candidates, this.careNotes);
  final List<AiCandidate> candidates;

  /// Catatan perawatan singkat dari model (boleh kosong).
  final String careNotes;
}

/// Parse isi pesan model menjadi kandidat. Toleran terhadap pagar kode
/// ```json dan teks pembuka/penutup di sekitar objek JSON. Melempar
/// Exception bila tidak ada kandidat yang bisa dibaca — hasil tidak
/// pernah dikarang.
AiIdentificationResult parseChatIdentification(String content) {
  var text = content.trim();
  text = text
      .replaceAll(RegExp(r'^```(?:json)?\s*', multiLine: true), '')
      .replaceAll(RegExp(r'\s*```\s*$', multiLine: true), '')
      .trim();
  final start = text.indexOf('{');
  final end = text.lastIndexOf('}');
  if (start < 0 || end <= start) {
    throw Exception(
      'Model tidak mengembalikan JSON identifikasi. '
      'Coba model vision lain, atau periksa apakah model mendukung gambar.',
    );
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(text.substring(start, end + 1));
  } catch (_) {
    throw Exception(
      'JSON dari model tidak bisa dibaca. Coba lagi atau ganti model.',
    );
  }
  if (decoded is! Map) {
    throw Exception('Format hasil model tidak dikenali.');
  }
  final rawList =
      decoded['candidates'] ?? decoded['results'] ?? decoded['kandidat'];
  if (rawList is! List || rawList.isEmpty) {
    throw Exception('Model tidak menemukan kandidat tanaman pada foto ini.');
  }
  double scoreOf(Object? v) {
    final n = v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;
    final scaled = n > 1 ? n / 100 : n;
    return scaled.clamp(0, 1).toDouble();
  }

  final candidates = <AiCandidate>[];
  for (final e in rawList.take(5)) {
    if (e is! Map) continue;
    final latin =
        (e['scientific_name'] as String?) ??
        (e['latin'] as String?) ??
        (e['scientificName'] as String?) ??
        '';
    final name =
        (e['common_name'] as String?) ??
        (e['name'] as String?) ??
        (e['commonName'] as String?) ??
        (latin.isNotEmpty ? latin : 'Tanaman tidak dikenal');
    candidates.add(
      AiCandidate(
        name,
        latin,
        scoreOf(e['confidence'] ?? e['score'] ?? e['probability']),
      ),
    );
  }
  if (candidates.isEmpty) {
    throw Exception('Kandidat dari model tidak bisa dibaca.');
  }
  candidates.sort((a, b) => b.score.compareTo(a.score));
  final care =
      (decoded['care_notes'] as String?) ??
      (decoded['care'] as String?) ??
      (decoded['perawatan'] as String?) ??
      '';
  return AiIdentificationResult(candidates, care.trim());
}

const aiIdentificationPrompt =
    'Kamu adalah ahli identifikasi tanaman untuk staf greenhouse. '
    'Identifikasi tanaman pada foto ini. Balas HANYA dengan JSON valid, '
    'tanpa teks lain, dengan format persis: '
    '{"candidates":[{"common_name":"nama umum Bahasa Indonesia",'
    '"scientific_name":"nama ilmiah Latin","confidence":0.0}],'
    '"care_notes":"catatan perawatan singkat Bahasa Indonesia"}. '
    'Berikan maksimal 3 kandidat terurut dari yang paling mungkin, '
    'confidence antara 0 dan 1. Bila foto bukan tanaman atau tidak '
    'jelas, kembalikan candidates kosong.';

/// Identifikasi via endpoint kompatibel OpenAI:
/// POST {baseUrl}/chat/completions dengan gambar data URI.
Future<AiIdentificationResult> identifyWithCustomProvider(
  String photoDataUri,
  AiProviderSettings settings, {
  http.Client? client,
}) async {
  final base = normalizeBaseUrl(settings.baseUrl);
  if (base.isEmpty) throw Exception('Base URL provider belum diisi.');
  if (settings.model.trim().isEmpty) {
    throw Exception(
      'Model belum dipilih. Tes endpoint di Profil lalu pilih model, '
      'atau ketik nama model manual.',
    );
  }
  if (!photoDataUri.startsWith('data:image')) {
    throw Exception('Foto tidak valid.');
  }
  final uri = Uri.tryParse('$base/chat/completions');
  if (uri == null || !uri.hasScheme) {
    throw Exception('Base URL tidak valid: ${settings.baseUrl}');
  }
  final payload = {
    'model': settings.model.trim(),
    'temperature': 0.1,
    'messages': [
      {
        'role': 'user',
        'content': [
          {'type': 'text', 'text': aiIdentificationPrompt},
          {
            'type': 'image_url',
            'image_url': {'url': photoDataUri},
          },
        ],
      },
    ],
  };
  final http.Response res;
  try {
    res = await (client ?? http.Client())
        .post(
          uri,
          headers: _authHeaders(settings.customApiKey),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 90));
  } on Exception catch (e) {
    throw Exception(
      'Tidak bisa menjangkau $base (${e.toString().replaceAll('Exception: ', '')}). '
      'Periksa base URL dan jaringan.',
    );
  }
  if (res.statusCode != 200) {
    throw Exception(
      '${_httpErrorId(res.statusCode, res.body)}. '
      'Periksa API key, nama model, dan apakah model mendukung gambar (vision).',
    );
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(res.body);
  } catch (_) {
    throw Exception('Respons provider bukan JSON yang valid.');
  }
  String? content;
  if (decoded is Map) {
    final choices = decoded['choices'];
    if (choices is List && choices.isNotEmpty && choices.first is Map) {
      final message = (choices.first as Map)['message'];
      if (message is Map) {
        final c = message['content'];
        if (c is String) {
          content = c;
        } else if (c is List) {
          // Sebagian provider mengembalikan content sebagai daftar bagian.
          content = [
            for (final part in c)
              if (part is Map && part['text'] is String) part['text'],
          ].join('\n');
        }
      }
    }
  }
  if (content == null || content.trim().isEmpty) {
    throw Exception(
      'Provider menjawab tanpa isi identifikasi. '
      'Pastikan model yang dipilih mendukung gambar (vision).',
    );
  }
  return parseChatIdentification(content);
}

// ── Server AGROPS (FastAPI) ──────────────────────────────────────────────────
// Kontrak:
//   GET  {base}/health            -> {"status":"ok", ...}
//   GET  {base}/v1/ai/status      -> {"providers":{...},
//                                     "default_provider":..., "anonymous_dev":...}
//   GET  {base}/v1/ai/models      -> {"models":[id, ...]}
//   POST {base}/v1/ai/identify    multipart file, organ, provider, model?
//                                 -> {"provider","model","candidates":[...],
//                                     "disclaimer"}
//   Error: {"detail":"pesan Bahasa Indonesia"}
// Auth: Bearer token sesi Supabase bila login. API key provider hanya
// ada di server; HP tidak pernah menyimpannya untuk mode ini.

/// Rapikan Base URL Server AGROPS: seperti [normalizeBaseUrl], plus
/// path /v1 di akhir dibuang karena aplikasi menambah /v1/... sendiri
/// (pengguna sering menempelnya dari mode endpoint kustom).
String normalizeAgropsServerBaseUrl(String raw) {
  var s = normalizeBaseUrl(raw);
  if (s.endsWith('/v1')) s = s.substring(0, s.length - 3);
  while (s.endsWith('/')) {
    s = s.substring(0, s.length - 1);
  }
  return s;
}

/// Status provider di Server AGROPS dari GET /v1/ai/status.
class AgropsServerStatus {
  const AgropsServerStatus({
    required this.plantnetConfigured,
    required this.openAiConfigured,
    this.openAiModel = '',
    this.defaultProvider = '',
    this.anonymousDev = false,
  });

  final bool plantnetConfigured;
  final bool openAiConfigured;
  final String openAiModel;
  final String defaultProvider;
  final bool anonymousDev;

  /// Baris ringkasan untuk ditampilkan di Profil.
  List<String> get summaryLines => [
    'Pl@ntNet di server: '
        '${plantnetConfigured ? 'terkonfigurasi' : 'belum terkonfigurasi'}',
    'OpenAI-compatible di server: '
        '${openAiConfigured ? 'terkonfigurasi' : 'belum terkonfigurasi'}'
        '${openAiModel.trim().isNotEmpty ? ' · model ${openAiModel.trim()}' : ''}',
    if (defaultProvider.trim().isNotEmpty)
      'Provider default server: '
          '${agropsServerProviderLabel(defaultProvider.trim())}',
    if (anonymousDev) 'Mode dev anonim aktif di server (tanpa login diterima).',
  ];
}

/// Parse GET /v1/ai/status. Toleran terhadap field hilang; melempar
/// Exception bila bentuknya sama sekali tidak dikenali.
AgropsServerStatus parseAgropsServerStatus(Object? decoded) {
  if (decoded is! Map) {
    throw Exception(
      'Respons status Server AGROPS tidak dikenali. '
      'Pastikan Base URL menunjuk server AGROPS (FastAPI).',
    );
  }
  final providers = decoded['providers'];
  bool configured(String key) {
    if (providers is! Map) return false;
    final p = providers[key];
    return p is Map && p['configured'] == true;
  }

  String providerModel(String key) {
    if (providers is! Map) return '';
    final p = providers[key];
    if (p is Map && p['model'] is String) return p['model'] as String;
    return '';
  }

  return AgropsServerStatus(
    plantnetConfigured: configured('plantnet'),
    openAiConfigured: configured('openai_compatible'),
    openAiModel: providerModel('openai_compatible'),
    defaultProvider: decoded['default_provider'] is String
        ? decoded['default_provider'] as String
        : '',
    anonymousDev: decoded['anonymous_dev'] == true,
  );
}

/// True bila respons GET /health menyatakan server sehat.
bool parseAgropsServerHealth(Object? decoded) =>
    decoded is Map && decoded['status'] == 'ok';

/// Parse GET /v1/ai/models: {"models":[id, ...]}.
List<String> parseAgropsServerModels(Object? decoded) =>
    parseModelsResponse(decoded);

/// Pesan error Server AGROPS dari body {"detail": "..."} (FastAPI juga
/// bisa mengirim detail berupa daftar objek validasi). Murni & teruji.
/// [hasSession] membedakan pesan 401: belum login vs sesi ditolak.
String agropsServerErrorMessage(
  int status,
  String body, {
  bool hasSession = false,
}) {
  var detail = '';
  try {
    final j = jsonDecode(body);
    if (j is Map) {
      final d = j['detail'];
      if (d is String) {
        detail = d.trim();
      } else if (d is List) {
        detail = [
          for (final e in d)
            if (e is Map && e['msg'] is String) e['msg'] as String,
        ].join('; ');
      } else if (d is Map && d['message'] is String) {
        detail = (d['message'] as String).trim();
      }
    }
  } catch (_) {}
  if (status == 401 || status == 403) {
    final base = hasSession
        ? 'Server AGROPS menolak sesi loginmu (HTTP $status). '
              'Masuk ulang ke aplikasi, lalu coba lagi.'
        : 'Server AGROPS menolak tanpa login (HTTP $status). '
              'Login dulu dengan akun Supabase di aplikasi ini, atau '
              'aktifkan mode dev anonim di server untuk pengujian lokal.';
    return detail.isEmpty ? base : '$base Pesan server: $detail';
  }
  if (detail.isNotEmpty) return 'Server AGROPS: $detail (HTTP $status)';
  return 'Server AGROPS menjawab HTTP $status tanpa pesan detail. '
      'Periksa Base URL dan log server.';
}

/// Hasil identifikasi dari Server AGROPS.
class AgropsServerIdentification {
  const AgropsServerIdentification({
    required this.candidates,
    required this.provider,
    this.model = '',
    this.disclaimer = '',
  });

  final List<AiCandidate> candidates;

  /// Provider yang benar-benar dipakai server, mis. 'plantnet'.
  final String provider;
  final String model;
  final String disclaimer;

  String get providerLabel {
    final who = model.trim().isNotEmpty
        ? '${agropsServerProviderLabel(provider)} · ${model.trim()}'
        : agropsServerProviderLabel(provider);
    return 'Server AGROPS · $who';
  }
}

/// Parse respons POST /v1/ai/identify. Melempar Exception bila tidak
/// ada kandidat yang bisa dibaca — hasil tidak pernah dikarang.
AgropsServerIdentification parseAgropsServerIdentification(Object? decoded) {
  if (decoded is! Map) {
    throw Exception('Respons identifikasi Server AGROPS tidak dikenali.');
  }
  final rawList = decoded['candidates'];
  if (rawList is! List || rawList.isEmpty) {
    throw Exception(
      'Server AGROPS tidak menemukan kandidat tanaman pada foto ini.',
    );
  }
  double scoreOf(Object? v) {
    final n = v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;
    final scaled = n > 1 ? n / 100 : n;
    return scaled.clamp(0, 1).toDouble();
  }

  String strOf(Map e, List<String> keys) {
    for (final k in keys) {
      final v = e[k];
      if (v is String && v.trim().isNotEmpty) return v.trim();
    }
    return '';
  }

  final candidates = <AiCandidate>[];
  for (final e in rawList.take(5)) {
    if (e is! Map) continue;
    final latin = strOf(e, ['scientificName', 'scientific_name', 'latin']);
    final name = strOf(e, ['name', 'common_name', 'commonName']);
    candidates.add(
      AiCandidate(
        name.isNotEmpty
            ? name
            : (latin.isNotEmpty ? latin : 'Tanaman tidak dikenal'),
        latin,
        scoreOf(e['score'] ?? e['confidence'] ?? e['probability']),
      ),
    );
  }
  if (candidates.isEmpty) {
    throw Exception('Kandidat dari Server AGROPS tidak bisa dibaca.');
  }
  candidates.sort((a, b) => b.score.compareTo(a.score));
  return AgropsServerIdentification(
    candidates: candidates,
    provider: decoded['provider'] is String
        ? decoded['provider'] as String
        : 'auto',
    model: decoded['model'] is String ? decoded['model'] as String : '',
    disclaimer: decoded['disclaimer'] is String
        ? (decoded['disclaimer'] as String).trim()
        : '',
  );
}

Map<String, String> _serverHeaders(String? accessToken) => {
  if (accessToken != null && accessToken.trim().isNotEmpty)
    'Authorization': 'Bearer ${accessToken.trim()}',
};

Uri _serverUri(String base, String path, String rawBaseUrl) {
  final uri = Uri.tryParse('$base$path');
  if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
    throw Exception('Base URL server tidak valid: $rawBaseUrl');
  }
  return uri;
}

Exception _serverUnreachable(String base, Object e) => Exception(
  'Tidak bisa menjangkau Server AGROPS di $base '
  '(${e.toString().replaceAll('Exception: ', '')}). '
  'Periksa Base URL, pastikan server berjalan, dan HP berada di '
  'jaringan yang sama bila server lokal (mis. http://192.168.1.10:8000).',
);

Object? _decodeServerJson(String body, String what) {
  try {
    return jsonDecode(body);
  } catch (_) {
    throw Exception(
      'Respons $what dari server bukan JSON yang valid. '
      'Pastikan Base URL menunjuk Server AGROPS (FastAPI).',
    );
  }
}

/// Hasil Tes Koneksi ke Server AGROPS.
class AgropsServerConnection {
  const AgropsServerConnection({
    required this.status,
    required this.models,
    this.modelsError,
  });

  final AgropsServerStatus status;

  /// Daftar model dari GET /v1/ai/models (kosong bila gagal/kosong).
  final List<String> models;

  /// Pesan bila daftar model gagal diambil; tes koneksi tetap sukses
  /// selama /health + /v1/ai/status menjawab.
  final String? modelsError;
}

/// Tes Koneksi: GET /health lalu GET /v1/ai/status (Bearer token sesi
/// Supabase bila ada), lalu coba GET /v1/ai/models untuk dropdown.
/// Melempar Exception berbahasa Indonesia (tanpa membocorkan token).
Future<AgropsServerConnection> testAgropsServerConnection(
  String rawBaseUrl, {
  String? accessToken,
  http.Client? client,
}) async {
  final base = normalizeAgropsServerBaseUrl(rawBaseUrl);
  if (base.isEmpty) {
    throw Exception(
      'Base URL server belum diisi. Isi mis. http://192.168.1.10:8000 '
      'di Profil → Identifikasi AI → Server AGROPS.',
    );
  }
  final c = client ?? http.Client();
  final hasSession = accessToken != null && accessToken.trim().isNotEmpty;

  Future<http.Response> get(String path) async {
    try {
      return await c
          .get(
            _serverUri(base, path, rawBaseUrl),
            headers: _serverHeaders(accessToken),
          )
          .timeout(const Duration(seconds: 20));
    } on Exception catch (e) {
      if (e.toString().contains('Base URL server tidak valid')) rethrow;
      throw _serverUnreachable(base, e);
    }
  }

  final health = await get('/health');
  if (health.statusCode != 200) {
    throw Exception(
      agropsServerErrorMessage(
        health.statusCode,
        health.body,
        hasSession: hasSession,
      ),
    );
  }
  if (!parseAgropsServerHealth(_decodeServerJson(health.body, '/health'))) {
    throw Exception(
      'Server di $base menjawab /health tetapi statusnya bukan "ok". '
      'Pastikan itu Server AGROPS dan server dalam keadaan sehat.',
    );
  }

  final statusRes = await get('/v1/ai/status');
  if (statusRes.statusCode != 200) {
    throw Exception(
      agropsServerErrorMessage(
        statusRes.statusCode,
        statusRes.body,
        hasSession: hasSession,
      ),
    );
  }
  final status = parseAgropsServerStatus(
    _decodeServerJson(statusRes.body, '/v1/ai/status'),
  );

  var models = const <String>[];
  String? modelsError;
  try {
    final modelsRes = await get('/v1/ai/models');
    if (modelsRes.statusCode != 200) {
      modelsError = agropsServerErrorMessage(
        modelsRes.statusCode,
        modelsRes.body,
        hasSession: hasSession,
      );
    } else {
      models = parseAgropsServerModels(
        _decodeServerJson(modelsRes.body, '/v1/ai/models'),
      );
      if (models.isEmpty) {
        modelsError =
            'Daftar model dari server kosong; model tetap bisa '
            'diketik manual atau dikosongkan (default server).';
      }
    }
  } on Exception catch (e) {
    modelsError = e.toString().replaceAll('Exception: ', '');
  }
  return AgropsServerConnection(
    status: status,
    models: models,
    modelsError: modelsError,
  );
}

/// Identifikasi via Server AGROPS: POST {base}/v1/ai/identify multipart
/// (file, organ, provider, model opsional) dengan Bearer token sesi
/// Supabase bila login. Tanpa sesi dan server menolak 401, pesannya
/// menjelaskan harus login / mode dev anonim di server.
Future<AgropsServerIdentification> identifyWithAgropsServer(
  String photoDataUri,
  AiProviderSettings settings, {
  String? accessToken,
  String organ = 'auto',
  http.Client? client,
}) async {
  final base = normalizeAgropsServerBaseUrl(settings.serverBaseUrl);
  if (base.isEmpty) {
    throw Exception(
      'Base URL Server AGROPS belum diisi. Isi di Profil → '
      'Identifikasi AI → Server AGROPS.',
    );
  }
  if (!photoDataUri.startsWith('data:image')) {
    throw Exception('Foto tidak valid.');
  }
  final List<int> bytes;
  try {
    bytes = base64Decode(photoDataUri.split(',').last);
  } catch (_) {
    throw Exception('Foto tidak valid.');
  }
  final provider = agropsServerProviders.contains(settings.serverProvider)
      ? settings.serverProvider
      : 'auto';
  final req =
      http.MultipartRequest(
          'POST',
          _serverUri(base, '/v1/ai/identify', settings.serverBaseUrl),
        )
        ..headers.addAll(_serverHeaders(accessToken))
        ..fields['organ'] = organ
        ..fields['provider'] = provider
        ..files.add(
          http.MultipartFile.fromBytes('file', bytes, filename: 'tanaman.jpg'),
        );
  if (settings.serverModel.trim().isNotEmpty) {
    req.fields['model'] = settings.serverModel.trim();
  }
  final http.Response res;
  try {
    final streamed = await (client ?? http.Client())
        .send(req)
        .timeout(const Duration(seconds: 90));
    res = await http.Response.fromStream(streamed);
  } on Exception catch (e) {
    if (e.toString().contains('Base URL server tidak valid')) rethrow;
    throw _serverUnreachable(base, e);
  }
  if (res.statusCode != 200) {
    throw Exception(
      agropsServerErrorMessage(
        res.statusCode,
        res.body,
        hasSession: accessToken != null && accessToken.trim().isNotEmpty,
      ),
    );
  }
  return parseAgropsServerIdentification(
    _decodeServerJson(res.body, '/v1/ai/identify'),
  );
}
