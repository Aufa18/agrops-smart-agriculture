import 'dart:convert';

import 'package:agrops/agrops_ai.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('normalizeBaseUrl', () {
    test('buang garis miring akhir, path /v1 dibiarkan apa adanya', () {
      expect(
        normalizeBaseUrl('https://api.openai.com/v1/'),
        'https://api.openai.com/v1',
      );
      expect(
        normalizeBaseUrl('  https://openrouter.ai/api/v1/// '),
        'https://openrouter.ai/api/v1',
      );
      // Tanpa /v1 tidak ditambah sendiri — sesuai yang pengguna berikan.
      expect(
        normalizeBaseUrl('https://api.groq.com/openai'),
        'https://api.groq.com/openai',
      );
    });

    test('skema ditambah bila belum ada, lokal memakai http', () {
      expect(
        normalizeBaseUrl('api.openai.com/v1'),
        'https://api.openai.com/v1',
      );
      expect(
        normalizeBaseUrl('localhost:11434/v1'),
        'http://localhost:11434/v1',
      );
      expect(
        normalizeBaseUrl('192.168.1.10:1234/v1/'),
        'http://192.168.1.10:1234/v1',
      );
      expect(normalizeBaseUrl(''), '');
      expect(normalizeBaseUrl('   '), '');
    });
  });

  group('parseModelsResponse', () {
    test('format OpenAI standar', () {
      final models = parseModelsResponse(
        jsonDecode(
          '{"object":"list","data":[{"id":"gpt-4o"},{"id":"gpt-4o-mini"}]}',
        ),
      );
      expect(models, ['gpt-4o', 'gpt-4o-mini']);
    });

    test('varian: models/name, daftar polos, duplikat dibuang', () {
      expect(
        parseModelsResponse({
          'models': [
            {'name': 'llama3.2-vision'},
            {'id': 'llava'},
            {'id': 'llava'},
            'qwen2-vl',
            {'tanpa': 'id'},
          ],
        }),
        ['llama3.2-vision', 'llava', 'qwen2-vl'],
      );
      expect(parseModelsResponse(['a', 'b']), ['a', 'b']);
      expect(parseModelsResponse({'data': 'bukan-list'}), isEmpty);
      expect(parseModelsResponse(null), isEmpty);
    });
  });

  group('fetchProviderModels', () {
    test('mengirim Bearer key dan mem-parse daftar model', () async {
      late http.Request seen;
      final client = MockClient((req) async {
        seen = req;
        return http.Response(
          '{"data":[{"id":"model-a"},{"id":"model-b"}]}',
          200,
        );
      });
      final models = await fetchProviderModels(
        'https://contoh.provider/v1/',
        'kunci-rahasia',
        client: client,
      );
      expect(models, ['model-a', 'model-b']);
      expect(seen.url.toString(), 'https://contoh.provider/v1/models');
      expect(seen.headers['Authorization'], 'Bearer kunci-rahasia');
    });

    test('tanpa key tidak mengirim header Authorization', () async {
      late http.Request seen;
      final client = MockClient((req) async {
        seen = req;
        return http.Response('{"data":[{"id":"lokal"}]}', 200);
      });
      await fetchProviderModels('localhost:11434/v1', '', client: client);
      expect(seen.headers.containsKey('Authorization'), isFalse);
    });

    test('HTTP error menjadi pesan Indonesia tanpa membocorkan key', () async {
      final client = MockClient(
        (_) async =>
            http.Response('{"error":{"message":"Invalid API key"}}', 401),
      );
      await expectLater(
        fetchProviderModels(
          'https://x.example/v1',
          'kunci-rahasia',
          client: client,
        ),
        throwsA(
          predicate(
            (e) =>
                e.toString().contains('HTTP 401') &&
                !e.toString().contains('kunci-rahasia'),
          ),
        ),
      );
    });

    test('JSON rusak dan daftar kosong dilaporkan jujur', () async {
      final rusak = MockClient((_) async => http.Response('<html>', 200));
      await expectLater(
        fetchProviderModels('https://x.example/v1', '', client: rusak),
        throwsA(predicate((e) => e.toString().contains('bukan JSON'))),
      );
      final kosong = MockClient((_) async => http.Response('{"data":[]}', 200));
      await expectLater(
        fetchProviderModels('https://x.example/v1', '', client: kosong),
        throwsA(predicate((e) => e.toString().contains('manual'))),
      );
    });
  });

  group('parseChatIdentification', () {
    test('JSON polos', () {
      final r = parseChatIdentification(
        '{"candidates":[{"common_name":"Tomat","scientific_name":'
        '"Solanum lycopersicum","confidence":0.87}],'
        '"care_notes":"Siram pagi hari."}',
      );
      expect(r.candidates.single.name, 'Tomat');
      expect(r.candidates.single.latin, 'Solanum lycopersicum');
      expect(r.candidates.single.score, 0.87);
      expect(r.careNotes, 'Siram pagi hari.');
    });

    test('JSON berpagar kode dan teks pembuka', () {
      final r = parseChatIdentification(
        'Berikut hasilnya:\n```json\n'
        '{"candidates":[{"name":"Cabai","latin":"Capsicum annuum",'
        '"score":72}]}\n```',
      );
      expect(r.candidates.single.name, 'Cabai');
      // Skor persen dinormalisasi ke 0..1.
      expect(r.candidates.single.score, 0.72);
    });

    test('sampah dan kandidat kosong melempar error, tidak mengarang', () {
      expect(
        () => parseChatIdentification('Maaf, saya tidak bisa melihat gambar.'),
        throwsA(anything),
      );
      expect(
        () => parseChatIdentification('{"candidates":[]}'),
        throwsA(anything),
      );
      expect(() => parseChatIdentification('{bukan json}'), throwsA(anything));
    });
  });

  group('identifyWithCustomProvider', () {
    const settings = AiProviderSettings(
      mode: AiProviderMode.custom,
      baseUrl: 'https://contoh.provider/v1/',
      customApiKey: 'kunci',
      model: 'model-vision',
    );

    test(
      'mengirim chat/completions dengan gambar dan mem-parse hasil',
      () async {
        late http.Request seen;
        final client = MockClient((req) async {
          seen = req;
          return http.Response(
            jsonEncode({
              'choices': [
                {
                  'message': {
                    'content':
                        '{"candidates":[{"common_name":"Selada",'
                        '"scientific_name":"Lactuca sativa","confidence":0.9}],'
                        '"care_notes":"Jaga kelembapan."}',
                  },
                },
              ],
            }),
            200,
          );
        });
        final r = await identifyWithCustomProvider(
          'data:image/jpeg;base64,AAAA',
          settings,
          client: client,
        );
        expect(r.candidates.single.name, 'Selada');
        expect(
          seen.url.toString(),
          'https://contoh.provider/v1/chat/completions',
        );
        final body = jsonDecode(seen.body) as Map<String, dynamic>;
        expect(body['model'], 'model-vision');
        final content =
            ((body['messages'] as List).first as Map)['content'] as List;
        expect((content[1] as Map)['type'], 'image_url');
      },
    );

    test('model belum dipilih dan HTTP error dilaporkan jujur', () async {
      await expectLater(
        identifyWithCustomProvider(
          'data:image/jpeg;base64,AAAA',
          settings.copyWith(model: ''),
          client: MockClient((_) async => http.Response('{}', 200)),
        ),
        throwsA(predicate((e) => e.toString().contains('Model belum'))),
      );
      final gagal = MockClient(
        (_) async => http.Response(
          '{"error":{"message":"model does not support images"}}',
          400,
        ),
      );
      await expectLater(
        identifyWithCustomProvider(
          'data:image/jpeg;base64,AAAA',
          settings,
          client: gagal,
        ),
        throwsA(
          predicate(
            (e) =>
                e.toString().contains('HTTP 400') &&
                e.toString().contains('vision'),
          ),
        ),
      );
    });
  });

  test('AiProviderSettings bolak-balik JSON', () {
    const s = AiProviderSettings(
      mode: AiProviderMode.custom,
      baseUrl: 'http://localhost:11434/v1',
      customApiKey: '',
      model: 'llava',
    );
    final back = AiProviderSettings.fromJson(s.toJson());
    expect(back.mode, AiProviderMode.custom);
    expect(back.baseUrl, s.baseUrl);
    expect(back.model, 'llava');
    expect(back.customReady, isTrue);
    expect(const AiProviderSettings().customReady, isFalse);
  });
  group('Server AGROPS (FastAPI)', () {
    test('normalize Base URL server: skema lokal + /v1 dibuang', () {
      expect(
        normalizeAgropsServerBaseUrl('192.168.1.10:8000/'),
        'http://192.168.1.10:8000',
      );
      expect(
        normalizeAgropsServerBaseUrl('http://192.168.1.10:8000/v1/'),
        'http://192.168.1.10:8000',
      );
      expect(
        normalizeAgropsServerBaseUrl('api.agrops.example'),
        'https://api.agrops.example',
      );
      expect(normalizeAgropsServerBaseUrl('  '), '');
    });

    test('parse status provider/model/default/dev anonim', () {
      final status = parseAgropsServerStatus(
        jsonDecode(
          '{"providers":{"plantnet":{"configured":true},'
          '"openai_compatible":{"configured":true,"model":"gpt-4o-mini"}},'
          '"default_provider":"openai_compatible","anonymous_dev":true}',
        ),
      );
      expect(status.plantnetConfigured, isTrue);
      expect(status.openAiConfigured, isTrue);
      expect(status.openAiModel, 'gpt-4o-mini');
      expect(status.defaultProvider, 'openai_compatible');
      expect(status.anonymousDev, isTrue);
      expect(
        status.summaryLines.join('\n'),
        contains('OpenAI-compatible di server: terkonfigurasi'),
      );
      expect(status.summaryLines.join('\n'), contains('gpt-4o-mini'));
      expect(status.summaryLines.join('\n'), contains('Mode dev anonim'));
    });

    test('parse status toleran field hilang, bentuk asing melempar', () {
      final status = parseAgropsServerStatus({'providers': {}});
      expect(status.plantnetConfigured, isFalse);
      expect(status.openAiConfigured, isFalse);
      expect(status.anonymousDev, isFalse);
      expect(() => parseAgropsServerStatus('<html>'), throwsA(anything));
      expect(parseAgropsServerHealth({'status': 'ok'}), isTrue);
      expect(parseAgropsServerHealth({'status': 'down'}), isFalse);
      expect(
        parseAgropsServerModels({
          'models': ['gpt-4o-mini', 'llava', 'llava'],
        }),
        ['gpt-4o-mini', 'llava'],
      );
    });

    test('parse kandidat server: urut skor, label provider/model', () {
      final r = parseAgropsServerIdentification(
        jsonDecode(
          '{"provider":"openai_compatible","model":"gpt-4o-mini",'
          '"candidates":['
          '{"name":"Cabai Rawit","scientificName":"Capsicum frutescens",'
          '"score":23},'
          '{"name":"Tomat Ceri","scientificName":"Solanum lycopersicum",'
          '"score":0.94}],'
          '"disclaimer":"Hasil AI, verifikasi kembali."}',
        ),
      );
      expect(r.candidates.first.name, 'Tomat Ceri');
      expect(r.candidates.first.latin, 'Solanum lycopersicum');
      expect(r.candidates.last.score, 0.23);
      expect(
        r.providerLabel,
        'Server AGROPS · OpenAI-compatible · gpt-4o-mini',
      );
      expect(r.disclaimer, 'Hasil AI, verifikasi kembali.');

      final plantnet = parseAgropsServerIdentification({
        'provider': 'plantnet',
        'candidates': [
          {'name': 'Selada', 'scientificName': 'Lactuca sativa', 'score': 0.8},
        ],
      });
      expect(plantnet.providerLabel, 'Server AGROPS · Pl@ntNet');
      expect(
        () => parseAgropsServerIdentification({'candidates': []}),
        throwsA(anything),
      );
      expect(
        () => parseAgropsServerIdentification('bukan map'),
        throwsA(anything),
      );
    });

    test('parse error detail Indonesia + 401 tanpa/dengan sesi', () {
      expect(
        agropsServerErrorMessage(
          502,
          '{"detail":"Provider AI di server belum terkonfigurasi."}',
        ),
        contains('belum terkonfigurasi'),
      );
      final tanpaSesi = agropsServerErrorMessage(
        401,
        '{"detail":"Token tidak ada."}',
      );
      expect(tanpaSesi, contains('Login dulu'));
      expect(tanpaSesi, contains('mode dev anonim'));
      expect(tanpaSesi, contains('Token tidak ada.'));
      final denganSesi = agropsServerErrorMessage(
        401,
        '{"detail":"Token kedaluwarsa."}',
        hasSession: true,
      );
      expect(denganSesi, contains('Masuk ulang'));
      expect(
        agropsServerErrorMessage(422, '{"detail":[{"msg":"field required"}]}'),
        contains('field required'),
      );
      expect(agropsServerErrorMessage(500, '<html>'), contains('HTTP 500'));
    });

    test('persistensi mode server + JSON lama tetap terbaca', () {
      const s = AiProviderSettings(
        mode: AiProviderMode.server,
        serverBaseUrl: 'http://192.168.1.10:8000',
        serverProvider: 'openai_compatible',
        serverModel: 'gpt-4o-mini',
      );
      final back = AiProviderSettings.fromJson(s.toJson());
      expect(back.mode, AiProviderMode.server);
      expect(back.serverBaseUrl, s.serverBaseUrl);
      expect(back.serverProvider, 'openai_compatible');
      expect(back.serverModel, 'gpt-4o-mini');
      expect(back.serverReady, isTrue);
      // Mode server tidak menyimpan key/token apa pun.
      expect(
        s.toJson().keys,
        containsAll(['serverBaseUrl', 'serverProvider', 'serverModel']),
      );
      expect(
        s.toJson().keys.any((k) => k.toLowerCase().contains('token')),
        isFalse,
      );

      // JSON lama sebelum mode server: tanpa field server*.
      final lamaCustom = AiProviderSettings.fromJson({
        'mode': 'custom',
        'baseUrl': 'https://openrouter.ai/api/v1',
        'customApiKey': 'kunci',
        'model': 'model-vision',
      });
      expect(lamaCustom.mode, AiProviderMode.custom);
      expect(lamaCustom.serverBaseUrl, '');
      expect(lamaCustom.serverProvider, 'auto');
      expect(lamaCustom.serverReady, isFalse);

      final lamaPlantnet = AiProviderSettings.fromJson({'mode': 'plantnet'});
      expect(lamaPlantnet.mode, AiProviderMode.plantnet);
      final providerAneh = AiProviderSettings.fromJson({
        'mode': 'server',
        'serverProvider': 'provider-ngawur',
      });
      expect(providerAneh.serverProvider, 'auto');
      expect(
        const AiProviderSettings(mode: AiProviderMode.server).serverReady,
        isFalse,
      );
    });

    test(
      'Tes Koneksi: /health -> /v1/ai/status -> /v1/ai/models + Bearer',
      () async {
        final seen = <http.Request>[];
        final client = MockClient((req) async {
          seen.add(req);
          return switch (req.url.path) {
            '/health' => http.Response('{"status":"ok"}', 200),
            '/v1/ai/status' => http.Response(
              '{"providers":{"plantnet":{"configured":true},'
              '"openai_compatible":{"configured":false}},'
              '"default_provider":"plantnet","anonymous_dev":false}',
              200,
            ),
            '/v1/ai/models' => http.Response(
              '{"models":["model-a","model-b"]}',
              200,
            ),
            _ => http.Response('{"detail":"tidak ada"}', 404),
          };
        });
        final conn = await testAgropsServerConnection(
          '192.168.1.10:8000/v1',
          accessToken: 'token-sesi',
          client: client,
        );
        expect(seen.map((r) => r.url.toString()), [
          'http://192.168.1.10:8000/health',
          'http://192.168.1.10:8000/v1/ai/status',
          'http://192.168.1.10:8000/v1/ai/models',
        ]);
        expect(
          seen.every((r) => r.headers['Authorization'] == 'Bearer token-sesi'),
          isTrue,
        );
        expect(conn.status.plantnetConfigured, isTrue);
        expect(conn.models, ['model-a', 'model-b']);
        expect(conn.modelsError, isNull);
      },
    );

    test('Tes Koneksi: models gagal tetap sukses, status 401 jelas', () async {
      final modelsGagal = MockClient((req) async {
        return switch (req.url.path) {
          '/health' => http.Response('{"status":"ok"}', 200),
          '/v1/ai/status' => http.Response(
            '{"providers":{},"anonymous_dev":true}',
            200,
          ),
          _ => http.Response('{"detail":"Model belum diatur."}', 503),
        };
      });
      final conn = await testAgropsServerConnection(
        'http://localhost:8000',
        client: modelsGagal,
      );
      expect(conn.models, isEmpty);
      expect(conn.modelsError, contains('Model belum diatur.'));

      final ditolak = MockClient((req) async {
        return req.url.path == '/health'
            ? http.Response('{"status":"ok"}', 200)
            : http.Response('{"detail":"Harus login."}', 401);
      });
      await expectLater(
        testAgropsServerConnection('http://localhost:8000', client: ditolak),
        throwsA(
          predicate(
            (e) =>
                e.toString().contains('Login dulu') &&
                e.toString().contains('Harus login.'),
          ),
        ),
      );
      await expectLater(
        testAgropsServerConnection('  ', client: ditolak),
        throwsA(predicate((e) => e.toString().contains('Base URL'))),
      );
    });

    const serverSettings = AiProviderSettings(
      mode: AiProviderMode.server,
      serverBaseUrl: 'http://192.168.1.10:8000',
      serverProvider: 'openai_compatible',
      serverModel: 'gpt-4o-mini',
    );

    test(
      'identify server: multipart file/organ/provider/model + Bearer',
      () async {
        late http.Request seen;
        final client = MockClient((req) async {
          seen = req;
          return http.Response(
            jsonEncode({
              'provider': 'openai_compatible',
              'model': 'gpt-4o-mini',
              'candidates': [
                {
                  'name': 'Tomat',
                  'scientificName': 'Solanum lycopersicum',
                  'score': 0.9,
                },
              ],
              'disclaimer': 'Verifikasi kembali.',
            }),
            200,
          );
        });
        final r = await identifyWithAgropsServer(
          'data:image/jpeg;base64,AAAA',
          serverSettings,
          accessToken: 'token-sesi',
          client: client,
        );
        expect(r.candidates.single.name, 'Tomat');
        expect(r.providerLabel, contains('Server AGROPS'));
        expect(seen.url.toString(), 'http://192.168.1.10:8000/v1/ai/identify');
        expect(seen.headers['Authorization'], 'Bearer token-sesi');
        // MockClient memfinalisasi multipart menjadi Request biasa:
        // field terbaca dari body multipart-nya.
        expect(seen.body, contains('name="organ"'));
        expect(seen.body, contains('name="provider"'));
        expect(seen.body, contains('openai_compatible'));
        expect(seen.body, contains('name="model"'));
        expect(seen.body, contains('gpt-4o-mini'));
        expect(seen.body, contains('name="file"'));
        expect(seen.body, contains('tanaman.jpg'));
      },
    );

    test(
      'identify server: model kosong tidak dikirim, 401 tanpa sesi jelas',
      () async {
        late http.Request seen;
        final ok = MockClient((req) async {
          seen = req;
          return http.Response(
            '{"provider":"plantnet","candidates":'
            '[{"name":"Selada","scientificName":"Lactuca sativa",'
            '"score":0.8}]}',
            200,
          );
        });
        await identifyWithAgropsServer(
          'data:image/jpeg;base64,AAAA',
          serverSettings.copyWith(serverProvider: 'auto', serverModel: ''),
          client: ok,
        );
        expect(seen.body.contains('name="model"'), isFalse);
        expect(seen.headers.containsKey('Authorization'), isFalse);

        final ditolak = MockClient(
          (_) async => http.Response('{"detail":"Harus login."}', 401),
        );
        await expectLater(
          identifyWithAgropsServer(
            'data:image/jpeg;base64,AAAA',
            serverSettings,
            client: ditolak,
          ),
          throwsA(
            predicate(
              (e) =>
                  e.toString().contains('Login dulu') &&
                  e.toString().contains('mode dev anonim'),
            ),
          ),
        );
      },
    );
  });
}
