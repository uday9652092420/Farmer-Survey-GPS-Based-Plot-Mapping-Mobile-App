import 'dart:convert';

import 'plot.dart';

class Farmer {
  Farmer({
    required this.farmerId,
    required this.fullName,
    this.phone = '',
    this.village = '',
    this.district = '',
    this.state = '',
    this.surveyAnswers = const {},
    this.media = const [],
    this.signatureUrl,
    this.synced = false,
    this.plots = const [],
  });

  final String farmerId;
  String fullName;
  String phone;
  String village;
  String district;
  String state;
  Map<String, dynamic> surveyAnswers;
  List<String> media;
  String? signatureUrl;
  bool synced;
  List<Plot> plots;

  Map<String, dynamic> toJson({bool includePlots = false}) => {
        'farmerId': farmerId,
        'fullName': fullName,
        'phone': phone.isEmpty ? null : phone,
        'village': village,
        'district': district,
        'state': state,
        'surveyAnswers': surveyAnswers,
        'media': media,
        'signatureUrl': signatureUrl,
        if (includePlots) 'plots': plots.map((plot) => plot.toJson()).toList(),
      };

  Map<String, Object?> toDatabase() => {
        'farmer_id': farmerId,
        'full_name': fullName,
        'phone': phone,
        'village': village,
        'district': district,
        'state': state,
        'survey_answers': jsonEncode(surveyAnswers),
        'media': jsonEncode(media),
        'signature_url': signatureUrl,
        'synced': synced ? 1 : 0,
      };

  factory Farmer.fromDatabase(Map<String, Object?> row,
          [List<Plot> plots = const []]) =>
      Farmer(
        farmerId: row['farmer_id']! as String,
        fullName: row['full_name']! as String,
        phone: row['phone'] as String? ?? '',
        village: row['village'] as String? ?? '',
        district: row['district'] as String? ?? '',
        state: row['state'] as String? ?? '',
        surveyAnswers: Map<String, dynamic>.from(
            jsonDecode(row['survey_answers'] as String) as Map),
        media: (jsonDecode(row['media'] as String) as List<dynamic>)
            .cast<String>(),
        signatureUrl: row['signature_url'] as String?,
        synced: (row['synced'] as int? ?? 0) == 1,
        plots: plots,
      );

  factory Farmer.fromApiJson(Map<String, dynamic> json) => Farmer(
        farmerId: json['farmer_id'] as String,
        fullName: json['full_name'] as String,
        phone: json['phone'] as String? ?? '',
        village: json['village'] as String? ?? '',
        district: json['district'] as String? ?? '',
        state: json['state'] as String? ?? '',
        surveyAnswers:
            Map<String, dynamic>.from(json['survey_answers'] as Map? ?? {}),
        media: (json['media'] as List<dynamic>? ?? []).cast<String>(),
        signatureUrl: json['signature_url'] as String?,
        synced: true,
        plots: (json['plots'] as List<dynamic>? ?? [])
            .map((plot) =>
                Plot.fromApiJson(Map<String, dynamic>.from(plot as Map)))
            .toList(),
      );
}
