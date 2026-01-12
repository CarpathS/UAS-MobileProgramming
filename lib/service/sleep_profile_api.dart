import 'dart:convert';
import 'package:http/http.dart' as http;

String iconToAsset(String key) {
  switch (key) {
    case 'good':
      return 'assets/images/baikicon.png';
    case 'insomnia':
      return 'assets/images/jelek.png';
    case 'sleep_apnea':
      return 'assets/images/jelek.png';
    default:
      return 'assets/images/danger.png';
  }
}

class SleepProfileResult {
  final String label; // baik | sleep_apnea | insomnia
  final String icon;
  final String title;
  final String subtitle;
  final String description;
  final String? riskText;
  final List<String> recommendations;
  final double confidence;

  SleepProfileResult({
    required this.label,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.riskText,
    required this.recommendations,
    required this.confidence,
  });

  factory SleepProfileResult.fromJson(Map<String, dynamic> json) {
    return SleepProfileResult(
      label: json['label'] as String,
      icon: json['icon'],
      title: json['title'] as String,
      subtitle: json['subtitle'] as String,
      description: json['description'] as String,
      riskText: json['riskText'] as String?,
      recommendations: (json['recommendations'] as List)
          .map((e) => e.toString())
          .toList(),
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class SleepProfileApi {
  final String baseUrl;

  SleepProfileApi(this.baseUrl);

  Future<SleepProfileResult> fetchProfile({
    required String userId,
    required List<Map<String, dynamic>> logs,
  }) async {
    final uri = Uri.parse('$baseUrl/sleep/profile');

    final res = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'userId': userId,
            'logs': logs,
            'timezone': 'Asia/Jakarta',
          }),
        )
        .timeout(const Duration(seconds: 12));

    if (res.statusCode != 200) {
      throw Exception('Server error: ${res.statusCode} ${res.body}');
    }

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (data['status'] != 'ok') {
      throw Exception('Bad response: ${res.body}');
    }

    return SleepProfileResult.fromJson(data['profile'] as Map<String, dynamic>);
  }
}
