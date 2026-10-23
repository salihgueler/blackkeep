import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

http.Client createBlackkeepHttpClient() => _CookieSessionClient();

class _CookieSessionClient extends http.BaseClient {
  final http.Client _inner = IOClient();
  String? _cookie;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final cookie = _cookie;
    if (cookie != null) request.headers['cookie'] = cookie;
    final response = await _inner.send(request);
    final setCookie = response.headers['set-cookie'];
    if (setCookie != null && setCookie.isNotEmpty) {
      _cookie = setCookie.split(';').first;
    }
    return response;
  }

  @override
  void close() => _inner.close();
}
