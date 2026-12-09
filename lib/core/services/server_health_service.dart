import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../app/config/env.dart';

final serverHealthServiceProvider = Provider<ServerHealthService>((ref) {
  final service = ServerHealthService();
  ref.onDispose(() => service.dispose());
  return service;
});

enum ServerStatusState {
  checking,
  active,
  degraded,
  inactive,
}

class ServerSubItem {
  final String name;
  final bool isOnline;
  final bool isOptionalUnconfigured;
  final String detail;

  const ServerSubItem({
    required this.name,
    required this.isOnline,
    this.isOptionalUnconfigured = false,
    required this.detail,
  });
}

class ServerHealthItem {
  final String id;
  final String name;
  final String endpointLabel;
  final ServerStatusState status;
  final int? latencyMs;
  final String summary;
  final DateTime checkedAt;
  final List<ServerSubItem> subItems;

  const ServerHealthItem({
    required this.id,
    required this.name,
    required this.endpointLabel,
    required this.status,
    required this.latencyMs,
    required this.summary,
    required this.checkedAt,
    this.subItems = const [],
  });
}

class ServerHealthReport {
  final List<ServerHealthItem> items;
  final DateTime checkedAt;

  const ServerHealthReport({
    required this.items,
    required this.checkedAt,
  });

  int get activeCount =>
      items.where((i) => i.status == ServerStatusState.active).length;

  int get degradedCount =>
      items.where((i) => i.status == ServerStatusState.degraded).length;

  int get inactiveCount =>
      items.where((i) => i.status == ServerStatusState.inactive).length;
}

class ServerHealthService {
  static const List<String> _edgeFunctions = [
    'book-consultation',
    'process-topic-review',
    'send-notification',
  ];

  final http.Client _client;

  ServerHealthService({http.Client? client}) : _client = client ?? http.Client();

  String get _mlBaseUrl {
    if (Env.mlApiUrl.isNotEmpty) return Env.mlApiUrl.replaceAll(RegExp(r'/+$'), '');
    if (kIsWeb) return 'http://localhost:8000';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  String get _supabaseHostLabel {
    final uri = Uri.tryParse(Env.supabaseUrl);
    return uri?.host.isNotEmpty == true ? uri!.host : Env.supabaseUrl;
  }

  String get _mlHostLabel {
    final uri = Uri.tryParse(_mlBaseUrl);
    return uri?.host.isNotEmpty == true ? uri!.host : _mlBaseUrl;
  }

  /// Memeriksa status seluruh server utama SkripsiFlow secara paralel:
  /// 1. Supabase DB & Auth
  /// 2. ML API Render (FastAPI)
  /// 3. AI Advisor Provider (LLM)
  /// 4. Supabase Edge Functions
  Future<ServerHealthReport> checkAllServers() async {
    final supabaseFuture = _checkSupabaseDbAndAuth();
    final mlAndAiFuture = _checkMlApiAndAiAdvisor();
    final edgeFuture = _checkEdgeFunctions();

    final results = await Future.wait([
      supabaseFuture,
      mlAndAiFuture,
      edgeFuture,
    ]);

    final supabaseItem = results[0] as ServerHealthItem;
    final mlAndAi = results[1] as _MlAndAiResult;
    final edgeItem = results[2] as ServerHealthItem;

    return ServerHealthReport(
      items: [
        supabaseItem,
        mlAndAi.mlItem,
        mlAndAi.aiItem,
        edgeItem,
      ],
      checkedAt: DateTime.now(),
    );
  }

  Future<ServerHealthItem> _checkSupabaseDbAndAuth() async {
    final sw = Stopwatch()..start();
    bool dbOk = false;
    bool authOk = false;
    String? errorMsg;

    try {
      final client = Supabase.instance.client;
      await client
          .from('profiles')
          .select('id')
          .limit(1)
          .timeout(const Duration(seconds: 7));
      dbOk = true;
    } catch (e) {
      errorMsg = e.toString();
    }

    try {
      final authUri = Uri.parse('${Env.supabaseUrl}/auth/v1/health');
      final authResp = await _client.get(
        authUri,
        headers: {'apikey': Env.supabaseAnonKey},
      ).timeout(const Duration(seconds: 7));
      authOk = authResp.statusCode >= 200 && authResp.statusCode < 400;
    } catch (e) {
      errorMsg ??= e.toString();
    }

    sw.stop();
    final latency = sw.elapsedMilliseconds;
    final now = DateTime.now();

    final ServerStatusState status;
    final String summary;
    if (dbOk && authOk) {
      status = latency > 2500 ? ServerStatusState.degraded : ServerStatusState.active;
      summary = latency > 2500
          ? 'PostgreSQL & Auth aktif, namun respons lambat'
          : 'PostgreSQL, Auth & Realtime terhubung normal';
    } else if (dbOk || authOk) {
      status = ServerStatusState.degraded;
      summary = dbOk
          ? 'Database aktif, endpoint Auth tidak merespons'
          : 'Auth aktif, kueri Database gagal';
    } else {
      status = ServerStatusState.inactive;
      summary = _shortError(errorMsg, fallback: 'Tidak dapat menghubungi Supabase');
    }

    return ServerHealthItem(
      id: 'supabase',
      name: 'Supabase DB & Auth',
      endpointLabel: _supabaseHostLabel,
      status: status,
      latencyMs: latency,
      summary: summary,
      checkedAt: now,
      subItems: [
        ServerSubItem(
          name: 'PostgreSQL DB',
          isOnline: dbOk,
          detail: dbOk ? 'Aktif' : 'Gagal',
        ),
        ServerSubItem(
          name: 'Supabase Auth',
          isOnline: authOk,
          detail: authOk ? 'Aktif' : 'Gagal',
        ),
      ],
    );
  }

  Future<_MlAndAiResult> _checkMlApiAndAiAdvisor() async {
    final sw = Stopwatch()..start();
    final now = DateTime.now();

    try {
      final healthUri = Uri.parse('$_mlBaseUrl/health?probe_ai=true');
      final resp = await _client.get(healthUri).timeout(const Duration(seconds: 18));
      sw.stop();
      final latency = sw.elapsedMilliseconds;

      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
        final mlData = (decoded['ml_models'] as Map<String, dynamic>?) ?? {};
        final aiData = (decoded['ai_advisor'] as Map<String, dynamic>?) ?? {};

        final readyCount = (mlData['ready_count'] as num?)?.toInt() ?? 0;
        final totalCount = (mlData['total_count'] as num?)?.toInt() ?? 4;
        final allReady = mlData['all_ready'] == true;
        final mlDetails = (mlData['details'] as Map<String, dynamic>?) ?? {};

        final mlSubItems = mlDetails.entries.map((entry) {
          final map = entry.value as Map<String, dynamic>? ?? {};
          final isReady = map['ready'] == true;
          return ServerSubItem(
            name: _prettyModelName(entry.key),
            isOnline: isReady,
            detail: isReady ? 'Siap' : 'Tidak ada',
          );
        }).toList();

        final mlStatus = !allReady
            ? ServerStatusState.degraded
            : (latency >= 4000
                ? ServerStatusState.degraded
                : ServerStatusState.active);
        final mlSummary = !allReady
            ? '$readyCount/$totalCount model .joblib tersedia'
            : (latency >= 4000
                ? 'Aktif (Render baru bangun / cold start)'
                : '$readyCount/$totalCount model ML siap melayani prediksi');

        final mlItem = ServerHealthItem(
          id: 'ml_api',
          name: 'ML API Server (FastAPI)',
          endpointLabel: _mlHostLabel,
          status: mlStatus,
          latencyMs: latency,
          summary: mlSummary,
          checkedAt: now,
          subItems: mlSubItems,
        );

        final aiItem = _parseAiAdvisorItem(
          aiData: aiData,
          latencyMs: latency,
          checkedAt: now,
        );

        return _MlAndAiResult(mlItem: mlItem, aiItem: aiItem);
      }

      // Fallback bila Render masih menjalankan build lama sebelum endpoint /health di-deploy
      if (resp.statusCode == 404) {
        return await _checkMlApiLegacyFallback();
      }

      return _MlAndAiResult(
        mlItem: ServerHealthItem(
          id: 'ml_api',
          name: 'ML API Server (FastAPI)',
          endpointLabel: _mlHostLabel,
          status: ServerStatusState.inactive,
          latencyMs: latency,
          summary: 'Server mengembalikan HTTP ${resp.statusCode}',
          checkedAt: now,
        ),
        aiItem: ServerHealthItem(
          id: 'ai_advisor',
          name: 'AI Advisor Provider (LLM)',
          endpointLabel: '$_mlHostLabel/ai/*',
          status: ServerStatusState.inactive,
          latencyMs: null,
          summary: 'Tidak dapat memeriksa provider karena ML API error',
          checkedAt: now,
        ),
      );
    } catch (e) {
      sw.stop();
      final msg = e is TimeoutException
          ? 'Timeout >18 detik (Render sleep / offline)'
          : _shortError(e.toString(), fallback: 'Tidak terjangkau');
      return _MlAndAiResult(
        mlItem: ServerHealthItem(
          id: 'ml_api',
          name: 'ML API Server (FastAPI)',
          endpointLabel: _mlHostLabel,
          status: ServerStatusState.inactive,
          latencyMs: sw.elapsedMilliseconds,
          summary: msg,
          checkedAt: now,
        ),
        aiItem: ServerHealthItem(
          id: 'ai_advisor',
          name: 'AI Advisor Provider (LLM)',
          endpointLabel: '$_mlHostLabel/ai/*',
          status: ServerStatusState.inactive,
          latencyMs: null,
          summary: 'Tidak dapat diperiksa karena ML API tidak aktif',
          checkedAt: now,
        ),
      );
    }
  }

  Future<_MlAndAiResult> _checkMlApiLegacyFallback() async {
    final sw = Stopwatch()..start();
    final now = DateTime.now();
    try {
      final rootUri = Uri.parse('$_mlBaseUrl/');
      final resp = await _client.get(rootUri).timeout(const Duration(seconds: 15));
      sw.stop();
      final latency = sw.elapsedMilliseconds;
      final isUp = resp.statusCode == 200;

      return _MlAndAiResult(
        mlItem: ServerHealthItem(
          id: 'ml_api',
          name: 'ML API Server (FastAPI)',
          endpointLabel: _mlHostLabel,
          status: isUp
              ? (latency >= 4000
                  ? ServerStatusState.degraded
                  : ServerStatusState.active)
              : ServerStatusState.inactive,
          latencyMs: latency,
          summary: isUp
              ? 'Aktif (build lama — endpoint /health belum di-deploy)'
              : 'HTTP ${resp.statusCode}',
          checkedAt: now,
        ),
        aiItem: ServerHealthItem(
          id: 'ai_advisor',
          name: 'AI Advisor Provider (LLM)',
          endpointLabel: '$_mlHostLabel/ai/*',
          status: ServerStatusState.degraded,
          latencyMs: null,
          summary: 'Redeploy ml_api untuk status live provider via /health',
          checkedAt: now,
        ),
      );
    } catch (e) {
      sw.stop();
      return _MlAndAiResult(
        mlItem: ServerHealthItem(
          id: 'ml_api',
          name: 'ML API Server (FastAPI)',
          endpointLabel: _mlHostLabel,
          status: ServerStatusState.inactive,
          latencyMs: sw.elapsedMilliseconds,
          summary: _shortError(e.toString(), fallback: 'Tidak terjangkau'),
          checkedAt: now,
        ),
        aiItem: ServerHealthItem(
          id: 'ai_advisor',
          name: 'AI Advisor Provider (LLM)',
          endpointLabel: '$_mlHostLabel/ai/*',
          status: ServerStatusState.inactive,
          latencyMs: null,
          summary: 'Tidak dapat diperiksa karena ML API tidak aktif',
          checkedAt: now,
        ),
      );
    }
  }

  ServerHealthItem _parseAiAdvisorItem({
    required Map<String, dynamic> aiData,
    required int latencyMs,
    required DateTime checkedAt,
  }) {
    final isActive = aiData['active'] == true;
    final isConfigured = aiData['configured'] == true;
    final primary = aiData['primary_provider'] as String?;
    final rawProviders = (aiData['providers'] as List<dynamic>?) ?? [];

    final subItems = rawProviders.map((raw) {
      final p = raw as Map<String, dynamic>? ?? {};
      final configured = p['configured'] == true;
      final reachable = p['reachable'] == true;
      return ServerSubItem(
        name: (p['label'] ?? p['provider'] ?? 'Provider').toString(),
        isOnline: configured && reachable,
        isOptionalUnconfigured: !configured,
        detail: (p['detail'] ?? (configured ? 'Aktif' : 'Belum diisi')).toString(),
      );
    }).toList();

    final ServerStatusState status;
    final String summary;
    if (isActive) {
      final onlineCount = subItems.where((s) => s.isOnline).length;
      status = ServerStatusState.active;
      summary = 'Provider utama ${primary?.toUpperCase() ?? 'LLM'} aktif ($onlineCount provider siap)';
    } else if (isConfigured) {
      status = ServerStatusState.degraded;
      summary = 'API key terpasang, namun koneksi provider gagal/terbatas';
    } else {
      status = ServerStatusState.inactive;
      summary = 'Belum ada API key LLM yang dikonfigurasi di server';
    }

    return ServerHealthItem(
      id: 'ai_advisor',
      name: 'AI Advisor Provider (LLM)',
      endpointLabel: primary != null ? 'Utama: ${primary.toUpperCase()}' : 'Belum dikonfigurasi',
      status: status,
      latencyMs: latencyMs,
      summary: summary,
      checkedAt: checkedAt,
      subItems: subItems,
    );
  }

  Future<ServerHealthItem> _checkEdgeFunctions() async {
    final sw = Stopwatch()..start();
    final now = DateTime.now();

    final accessToken = Supabase.instance.client.auth.currentSession?.accessToken;
    final headers = <String, String>{
      'apikey': Env.supabaseAnonKey,
      'Authorization': 'Bearer ${accessToken ?? Env.supabaseAnonKey}',
    };

    final subItems = await Future.wait(
      _edgeFunctions.map((fnName) async {
        final uri = Uri.parse('${Env.supabaseUrl}/functions/v1/$fnName');
        try {
          final resp = await _client
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 7));
          // 200 = handler GET baru; 400/401/405 = fungsi ter-deploy (menolak GET tanpa body/auth)
          final isDeployed = resp.statusCode == 200 ||
              resp.statusCode == 400 ||
              resp.statusCode == 401 ||
              resp.statusCode == 405;
          return ServerSubItem(
            name: fnName,
            isOnline: isDeployed,
            detail: isDeployed
                ? (resp.statusCode == 200 ? 'Aktif' : 'Aktif (HTTP ${resp.statusCode})')
                : 'HTTP ${resp.statusCode}',
          );
        } catch (e) {
          return ServerSubItem(
            name: fnName,
            isOnline: false,
            detail: e is TimeoutException ? 'Timeout' : 'Offline',
          );
        }
      }),
    );

    sw.stop();
    final onlineCount = subItems.where((s) => s.isOnline).length;
    final total = subItems.length;

    final ServerStatusState status;
    final String summary;
    if (onlineCount == total) {
      status = ServerStatusState.active;
      summary = '$onlineCount/$total Edge Functions aktif & merespons';
    } else if (onlineCount > 0) {
      status = ServerStatusState.degraded;
      summary = 'Sebagian aktif ($onlineCount/$total fungsi merespons)';
    } else {
      status = ServerStatusState.inactive;
      summary = '0/$total Edge Functions tidak aktif atau belum di-deploy';
    }

    return ServerHealthItem(
      id: 'edge_functions',
      name: 'Supabase Edge Functions',
      endpointLabel: '$_supabaseHostLabel/functions/v1',
      status: status,
      latencyMs: sw.elapsedMilliseconds,
      summary: summary,
      checkedAt: now,
      subItems: subItems,
    );
  }

  String _prettyModelName(String key) {
    switch (key) {
      case 'linear_regression':
        return 'Linear Reg.';
      case 'logistic_regression':
        return 'Logistic Reg.';
      case 'naive_bayes':
        return 'Naive Bayes';
      case 'svm':
        return 'SVM';
      default:
        return key;
    }
  }

  String _shortError(String? raw, {required String fallback}) {
    if (raw == null || raw.trim().isEmpty) return fallback;
    final clean = raw.replaceAll('\n', ' ').trim();
    if (clean.length <= 72) return clean;
    return '${clean.substring(0, 69)}...';
  }

  void dispose() {
    _client.close();
  }
}

class _MlAndAiResult {
  final ServerHealthItem mlItem;
  final ServerHealthItem aiItem;

  const _MlAndAiResult({
    required this.mlItem,
    required this.aiItem,
  });
}
