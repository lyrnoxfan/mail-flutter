import 'dart:convert';
import 'package:http/http.dart' as http;

/// 服务端返回 {code, message, data}，code != 200 时抛异常
class ApiException implements Exception {
  final int code;
  final String message;
  ApiException(this.code, this.message);
  @override
  String toString() => message;
}

class AuthException extends ApiException {
  AuthException(super.code, super.message);
}

class MailApi {
  static const String base = 'https://mail.lyrnox.com/api';
  static const String ossBase = 'https://mail.lyrnox.com/api/oss/';

  String? token;
  final _client = http.Client();

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null && token!.isNotEmpty) 'Authorization': token!,
      };

  dynamic _unwrap(http.Response r) {
    dynamic body;
    try {
      body = jsonDecode(r.body);
    } catch (_) {
      throw ApiException(r.statusCode, '服务器返回异常 (${r.statusCode})');
    }
    if (body is Map && body['code'] is int) {
      final code = body['code'] as int;
      final msg = '${body['message'] ?? ''}';
      if (code == 200) return body['data'];
      if (code == 401) throw AuthException(code, msg.isEmpty ? '登录已过期' : msg);
      throw ApiException(code, msg.isEmpty ? '请求失败' : msg);
    }
    throw ApiException(r.statusCode, '服务器返回异常');
  }

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$base$path').replace(queryParameters: query);

  Future<dynamic> get(String path, [Map<String, String>? query]) async =>
      _unwrap(await _client.get(_uri(path, query), headers: _headers));

  Future<dynamic> post(String path, Object body) async => _unwrap(
      await _client.post(_uri(path), headers: _headers, body: jsonEncode(body)));

  Future<dynamic> put(String path, Object body) async => _unwrap(
      await _client.put(_uri(path), headers: _headers, body: jsonEncode(body)));

  Future<dynamic> delete(String path, [Map<String, String>? query]) async =>
      _unwrap(await _client.delete(_uri(path, query), headers: _headers));

  // ---- 业务接口 ----

  Future<String> login(String email, String password) async {
    final data = await post('/login', {'email': email, 'password': password});
    return '${data['token']}';
  }

  Future<void> logout() async {
    try {
      await delete('/logout');
    } catch (_) {}
  }

  Future<Map<String, dynamic>> loginUserInfo() async =>
      Map<String, dynamic>.from(await get('/my/loginUserInfo'));

  Future<List<dynamic>> accountList() async {
    final data = await get('/account/list', {'size': '30'});
    return data is List ? data : [];
  }

  /// 邮件列表：type 0=收件 1=已发；返回 {list,total,latestEmail}
  Future<Map<String, dynamic>> emailList({
    required int accountId,
    required int allReceive,
    required int type,
    int emailId = 0,
    int size = 20,
  }) async {
    final data = await get('/email/list', {
      'accountId': '$accountId',
      'allReceive': '$allReceive',
      'type': '$type',
      'emailId': '$emailId',
      'size': '$size',
      'full': '1',
    });
    return Map<String, dynamic>.from(data);
  }

  Future<List<dynamic>> starList({int emailId = 0, int size = 20}) async {
    final data = await get('/star/list', {
      'emailId': '$emailId',
      'size': '$size',
      'full': '1',
    });
    return data is List ? data : [];
  }

  Future<void> markRead(List<int> emailIds) async {
    if (emailIds.isEmpty) return;
    await put('/email/read', {'emailIds': emailIds});
  }

  Future<void> deleteEmails(List<int> emailIds) async {
    if (emailIds.isEmpty) return;
    await delete('/email/delete', {'emailIds': emailIds.join(',')});
  }

  Future<void> starAdd(int emailId) async => await post('/star/add', {'emailId': emailId});
  Future<void> starCancel(int emailId) async =>
      await delete('/star/cancel', {'emailId': '$emailId'});

  Future<void> sendEmail({
    required int accountId,
    required List<String> receiveEmail,
    required String subject,
    required String contentHtml,
    required String text,
  }) async {
    await post('/email/send', {
      'accountId': accountId,
      'receiveEmail': receiveEmail,
      'subject': subject,
      'content': contentHtml,
      'text': text,
    });
  }

  /// 全部邮件（需管理员权限）
  Future<Map<String, dynamic>> allEmailList({int emailId = 0, int size = 20, int type = 0}) async {
    final data = await get('/allEmail/list', {
      'emailId': '$emailId',
      'size': '$size',
      'type': '$type',
      'full': '1',
    });
    return Map<String, dynamic>.from(data);
  }

  String attachmentUrl(String key) =>
      key.startsWith('http') ? key : '$ossBase$key';
}

final api = MailApi();
