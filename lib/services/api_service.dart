import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/farmer.dart';

class ApiService {
  ApiService({
    http.Client? client,
    String? baseUrl,
  })  : _client = client ?? http.Client(),
        baseUrl = (baseUrl ??
                const String.fromEnvironment(
                  'API_BASE_URL',
                  defaultValue: 'http://10.0.2.2:3000/api',
                ))
            .replaceAll(RegExp(r'/$'), '');

  final http.Client _client;
  final String baseUrl;

  Future<int> syncFarmers(
    List<Farmer> farmers, {
    List<String> deletedFarmerIds = const [],
    List<String> deletedPlotIds = const [],
  }) async {
    final uploaded = <String, String>{};
    Future<String> upload(String localPath) async {
      if (localPath.startsWith('http://') || localPath.startsWith('https://')) {
        return localPath;
      }
      if (uploaded.containsKey(localPath)) return uploaded[localPath]!;
      final file = File(localPath);
      if (!await file.exists()) {
        throw Exception('Media file is missing: $localPath');
      }
      final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/media'))
        ..files.add(await http.MultipartFile.fromPath('file', localPath));
      final streamed =
          await _client.send(request).timeout(const Duration(minutes: 5));
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final body = jsonDecode(response.body);
        throw Exception(body is Map
            ? body['error'] ?? 'Media upload failed.'
            : 'Media upload failed.');
      }
      final url =
          (jsonDecode(response.body) as Map<String, dynamic>)['url'] as String;
      uploaded[localPath] = url;
      return url;
    }

    final payload = <Map<String, dynamic>>[];
    for (final farmer in farmers) {
      final json = farmer.toJson(includePlots: true);
      json['media'] = await Future.wait(farmer.media.map(upload));
      if (farmer.signatureUrl != null && farmer.signatureUrl!.isNotEmpty) {
        json['signatureUrl'] = await upload(farmer.signatureUrl!);
      }
      final answers = Map<String, dynamic>.from(farmer.surveyAnswers);
      for (final key in [
        'imagePath',
        'videoPath',
        'audioPath',
        'documentPath'
      ]) {
        final path = answers[key] as String?;
        if (path != null && path.isNotEmpty) answers[key] = await upload(path);
      }
      json['surveyAnswers'] = answers;
      json['plots'] = await Future.wait(farmer.plots.map((plot) async {
        final plotJson = plot.toJson();
        plotJson['media'] = await Future.wait(plot.media.map(upload));
        return plotJson;
      }));
      payload.add(json);
    }
    final response = await _client
        .post(
          Uri.parse('$baseUrl/farmers/sync'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'farmers': payload,
            'deletedFarmerIds': deletedFarmerIds,
            'deletedPlotIds': deletedPlotIds,
          }),
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final body = jsonDecode(response.body);
      throw Exception(
          body is Map ? body['error'] ?? 'Sync failed.' : 'Sync failed.');
    }
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return body['synced'] as int;
  }

  Future<List<Farmer>> fetchFarmers() async {
    final response = await _client
        .get(Uri.parse('$baseUrl/farmers'))
        .timeout(const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final body = jsonDecode(response.body);
      throw Exception(
        body is Map
            ? body['error'] ?? 'Could not load farmers.'
            : 'Could not load farmers.',
      );
    }
    return (jsonDecode(response.body) as List<dynamic>)
        .map((farmer) =>
            Farmer.fromApiJson(Map<String, dynamic>.from(farmer as Map)))
        .toList();
  }
}
