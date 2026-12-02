/// Talks to the website API (docs/API.md).
library;

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'config.dart';

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class BundleDownload {
  const BundleDownload(this.text, this.etag);
  final String text;
  final String? etag;
}

class Api {
  Api._();
  static final Api instance = Api._();

  final http.Client _client = http.Client();

  Map<String, String> get _headers => {'X-NCS-Key': kApiKey, 'Accept': 'application/json'};

  Uri _uri(Map<String, String> params) => Uri.parse('${kSiteBase}api/').replace(queryParameters: params);

  Future<http.Response> _get(Map<String, String> params, {Map<String, String>? extra, Duration timeout = const Duration(seconds: 25)}) async {
    final http.Response res;
    try {
      res = await _client.get(_uri(params), headers: {..._headers, ...?extra}).timeout(timeout);
    } on TimeoutException {
      throw ApiException('The website took too long to answer.');
    } catch (_) {
      throw ApiException('No internet connection.');
    }
    if (res.statusCode == 403) throw ApiException('The app key was not accepted (403).');
    if (res.statusCode == 429) throw ApiException('Too many requests - please try again later.');
    if (res.statusCode != 200 && res.statusCode != 304) throw ApiException('Website error ${res.statusCode}.');
    return res;
  }

  Map<String, dynamic> _json(http.Response res) => jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;

  /// version per language, e.g. {'nepali': '0ac38e905bf971a0', ...}
  Future<Map<String, String>> versions() async {
    final j = _json(await _get({'r': 'version'}));
    final langs = (j['langs'] as Map?) ?? const {};
    return langs.map((k, v) => MapEntry(k.toString(), ((v as Map)['version'] ?? '').toString()));
  }

  /// every song with lyrics; null when unchanged since [etag] (304)
  Future<BundleDownload?> bundle(String lang, {String? etag}) async {
    final res = await _get({'r': 'bundle', 'lang': lang},
        extra: etag == null ? null : {'If-None-Match': etag}, timeout: const Duration(seconds: 90));
    if (res.statusCode == 304) return null;
    return BundleDownload(utf8.decode(res.bodyBytes), res.headers['etag']);
  }

  /// Top Views: list of [id, views]
  Future<List<(String, int)>> top(String lang, {int limit = 50}) async {
    final j = _json(await _get({'r': 'top', 'lang': lang, 'limit': '$limit'}));
    return (j['songs'] as List? ?? const [])
        .map((s) => ((s as Map)['id'].toString(), (s['views'] as num).toInt()))
        .toList();
  }

  /// Count one view (same Top Views as the website). Errors are ignored.
  Future<void> view(String lang, String id) async {
    try {
      await _client
          .post(_uri({'r': 'view'}), headers: _headers, body: {'lang': lang, 'id': id})
          .timeout(const Duration(seconds: 15));
    } catch (_) {}
  }
}
