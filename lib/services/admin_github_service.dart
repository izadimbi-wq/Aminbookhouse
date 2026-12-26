import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

/// Stores a Fine-grained GitHub token on-device and provides scoped Contents API
/// access for the two Aminbookhouse repositories.
class AdminGitHubService {
  AdminGitHubService._();
  static final AdminGitHubService instance = AdminGitHubService._();

  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'aminbookhouse_admin_github_token';
  static const _apiBase = 'https://api.github.com';
  static const repositories = <String>[
    'izadimbi-wq/Aminbookhouse',
    'izadimbi-wq/Windows-aminbookhouse',
  ];

  Future<bool> hasToken() async =>
      (await _storage.read(key: _tokenKey))?.isNotEmpty == true;

  Future<void> saveToken(String token) async {
    final value = token.trim();
    if (!value.startsWith('github_pat_')) {
      throw const FormatException('توکن باید از نوع Fine-grained باشد.');
    }
    final previous = await _storage.read(key: _tokenKey);
    await _storage.write(key: _tokenKey, value: value);
    try {
      await verifyRepositoryAccess();
    } catch (_) {
      if (previous == null || previous.isEmpty) {
        await _storage.delete(key: _tokenKey);
      } else {
        await _storage.write(key: _tokenKey, value: previous);
      }
      rethrow;
    }
  }

  Future<void> clearToken() => _storage.delete(key: _tokenKey);

  Future<Map<String, dynamic>> verifyRepositoryAccess() async {
    final results = <String, dynamic>{};
    for (final repository in repositories) {
      final response = await _request('GET', '/repos/$repository');
      if (response.statusCode != 200) {
        throw StateError(_githubError(response, repository));
      }
      final repositoryInfo = jsonDecode(response.body) as Map<String, dynamic>;
      final permissions = repositoryInfo['permissions'];
      final canWriteContents =
          permissions is Map<String, dynamic> && permissions['push'] == true;
      if (!canWriteContents) {
        throw StateError(
          'توکن برای مخزن $repository دسترسی نوشتن ندارد. '
          'در تنظیمات Fine-grained token، دسترسی Contents را روی Read and write قرار دهید.',
        );
      }
      results[repository] = repositoryInfo;
    }
    return results;
  }

  Future<GitHubFileSnapshot> readFile({
    required String repository,
    required String path,
    required String branch,
  }) async {
    _validateRepository(repository);
    final response = await _request(
      'GET',
      '/repos/$repository/contents/${path.split('/').map(Uri.encodeComponent).join('/')}?ref=${Uri.encodeQueryComponent(branch)}',
    );
    if (response.statusCode != 200) {
      throw StateError(_githubError(response, '$repository/$path'));
    }
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final encoded = (json['content'] as String).replaceAll(RegExp(r'\s'), '');
    return GitHubFileSnapshot(
      content: utf8.decode(base64.decode(base64.normalize(encoded))),
      sha: json['sha'] as String,
    );
  }

  Future<void> writeFile({
    required String repository,
    required String path,
    required String branch,
    required String content,
    required String currentSha,
    required String message,
  }) async {
    _validateRepository(repository);
    final response = await _request(
      'PUT',
      '/repos/$repository/contents/${path.split('/').map(Uri.encodeComponent).join('/')}',
      body: {
        'message': message,
        'content': base64.encode(utf8.encode(content)),
        'sha': currentSha,
        'branch': branch,
      },
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw StateError(_githubError(response, '$repository/$path'));
    }
  }

  void _validateRepository(String repository) {
    if (!repositories.contains(repository)) {
      throw ArgumentError('Repository is not allowed: $repository');
    }
  }

  Future<http.Response> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final token = await _storage.read(key: _tokenKey);
    if (token == null || token.isEmpty) {
      throw StateError('ابتدا توکن GitHub را در تنظیمات پنل وارد کنید.');
    }
    final uri = Uri.parse('$_apiBase$path');
    final headers = {
      'Accept': 'application/vnd.github+json',
      'Authorization': 'Bearer $token',
      'X-GitHub-Api-Version': '2022-11-28',
      'Content-Type': 'application/json',
    };
    switch (method) {
      case 'GET':
        return http.get(uri, headers: headers).timeout(const Duration(seconds: 25));
      case 'PUT':
        return http.put(uri, headers: headers, body: jsonEncode(body)).timeout(const Duration(seconds: 25));
      default:
        throw ArgumentError('Unsupported HTTP method: $method');
    }
  }

  String _githubError(http.Response response, String target) {
    var detail = response.body;
    try {
      detail = (jsonDecode(response.body) as Map<String, dynamic>)['message']?.toString() ?? detail;
    } catch (_) {}
    return 'GitHub ($target) — HTTP ${response.statusCode}: $detail';
  }
}

class GitHubFileSnapshot {
  const GitHubFileSnapshot({required this.content, required this.sha});
  final String content;
  final String sha;
}
