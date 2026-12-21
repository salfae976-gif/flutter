
import "dart:async";
import "dart:convert";
import "package:http/http.dart" as http;


class ApiClient{
  static const Duration _timeout = Duration(seconds: 15);

  Map<String, dynamic> _handleResponse(
    http.Response response,
  ) {
    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      throw Exception('Format respon server tidak valid (${response.statusCode}).');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (data is Map<String, dynamic>) {
        return data;
      }
      return Map<String, dynamic>.from(data);
    }

    throw Exception(
      (data is Map && data['message'] != null)
          ? data['message']
          : 'Terjadi kesalahan pada server (${response.statusCode}).',
    );
  }

  Future<Map<String, dynamic>> get(
    String url, {
    Map<String, String>? headers,
  }) async {
    final response = await http
        .get(
          Uri.parse(url),
          headers: {
            'Content-Type': 'application/json',
            'ngrok-skip-browser-warning': 'true',
            ...?headers,
          },
        )
        .timeout(
          _timeout,
          onTimeout: () => throw TimeoutException(
            'Server tidak merespons. Pastikan XAMPP (Apache & MySQL) dan ngrok aktif.',
          ),
        );
    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> post(
    String url,{
    Map<String, dynamic>? body,
    Map<String, dynamic>? headers,
}) async {
  final response = await http
      .post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true',
          ...?headers,
        },
        body: jsonEncode(body),
      )
      .timeout(
        _timeout,
        onTimeout: () => throw TimeoutException(
          'Server tidak merespons. Pastikan XAMPP (Apache & MySQL) dan ngrok aktif.',
        ),
      );
  return _handleResponse(response);
}

  Future<Map<String, dynamic>> upload(
    String url,{
    required String filePath,
    required String fieldName,
    Map<String, String>? fields,
}) async {
  final request = http.MultipartRequest(
    'POST',
    Uri.parse(url),
  );
  request.headers['ngrok-skip-browser-warning'] = 'true';

  request.files.add(
    await http.MultipartFile.fromPath(
      fieldName,
      filePath,
    ),
  );

  if (fields != null) {
    request.fields.addAll(fields);
  }

  final streamedResponse = await request.send().timeout(
    const Duration(seconds: 30),
    onTimeout: () => throw TimeoutException(
      'Upload terlalu lama. Pastikan koneksi & XAMPP aktif.',
    ),
  );

  final response = await http.Response.fromStream(
    streamedResponse,
  );

  return _handleResponse(response);
}
}
