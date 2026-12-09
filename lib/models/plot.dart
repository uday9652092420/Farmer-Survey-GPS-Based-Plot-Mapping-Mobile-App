import 'dart:convert';

import 'geo_point.dart';

class Plot {
  Plot({
    required this.plotId,
    required this.farmerId,
    this.surveyNumber = '',
    this.ownership = '',
    this.cropType = '',
    this.irrigationSource = '',
    this.soilType = '',
    this.areaSqM = 0,
    this.geometry = const [],
    this.media = const [],
    this.details = const {},
    this.synced = false,
  });

  final String plotId;
  final String farmerId;
  String surveyNumber;
  String ownership;
  String cropType;
  String irrigationSource;
  String soilType;
  double areaSqM;
  List<GeoPoint> geometry;
  List<String> media;
  Map<String, dynamic> details;
  bool synced;

  Map<String, dynamic> toJson() => {
        'plotId': plotId,
        'farmerId': farmerId,
        'surveyNumber': surveyNumber,
        'ownership': ownership,
        'cropType': cropType,
        'irrigationSource': irrigationSource,
        'soilType': soilType,
        'areaSqM': areaSqM,
        'geometry': geometry.length < 3
            ? null
            : {
                'type': 'Polygon',
                'coordinates': [
                  [
                    ...geometry
                        .map((point) => [point.longitude, point.latitude]),
                    [geometry.first.longitude, geometry.first.latitude],
                  ],
                ],
              },
        'media': media,
        'details': details,
      };

  Map<String, Object?> toDatabase() => {
        'plot_id': plotId,
        'farmer_id': farmerId,
        'survey_number': surveyNumber,
        'ownership': ownership,
        'crop_type': cropType,
        'irrigation_source': irrigationSource,
        'soil_type': soilType,
        'area_sq_m': areaSqM,
        'geometry':
            jsonEncode(geometry.map((point) => point.toJson()).toList()),
        'media': jsonEncode(media),
        'details': jsonEncode(details),
        'synced': synced ? 1 : 0,
      };

  factory Plot.fromDatabase(Map<String, Object?> row) {
    final rawPoints = jsonDecode(row['geometry'] as String) as List<dynamic>;
    return Plot(
      plotId: row['plot_id']! as String,
      farmerId: row['farmer_id']! as String,
      surveyNumber: row['survey_number'] as String? ?? '',
      ownership: row['ownership'] as String? ?? '',
      cropType: row['crop_type'] as String? ?? '',
      irrigationSource: row['irrigation_source'] as String? ?? '',
      soilType: row['soil_type'] as String? ?? '',
      areaSqM: (row['area_sq_m'] as num?)?.toDouble() ?? 0,
      geometry: rawPoints
          .map((point) =>
              GeoPoint.fromJson(Map<String, dynamic>.from(point as Map)))
          .toList(),
      media:
          (jsonDecode(row['media'] as String) as List<dynamic>).cast<String>(),
      details: Map<String, dynamic>.from(
          jsonDecode(row['details'] as String) as Map),
      synced: (row['synced'] as int? ?? 0) == 1,
    );
  }

  factory Plot.fromApiJson(Map<String, dynamic> json) {
    final geometry = json['geometry'] as Map<String, dynamic>?;
    final rings = geometry?['coordinates'] as List<dynamic>?;
    final ring = rings == null || rings.isEmpty
        ? <dynamic>[]
        : rings.first as List<dynamic>;
    final points = ring.map((coordinate) {
      final values = coordinate as List<dynamic>;
      return GeoPoint(
          (values[1] as num).toDouble(), (values[0] as num).toDouble());
    }).toList();
    if (points.length > 1 &&
        points.first.latitude == points.last.latitude &&
        points.first.longitude == points.last.longitude) {
      points.removeLast();
    }
    return Plot(
      plotId: json['plot_id'] as String,
      farmerId: json['farmer_id'] as String,
      surveyNumber: json['survey_number'] as String? ?? '',
      ownership: json['ownership'] as String? ?? '',
      cropType: json['crop_type'] as String? ?? '',
      irrigationSource: json['irrigation_source'] as String? ?? '',
      soilType: json['soil_type'] as String? ?? '',
      areaSqM: (json['area_sq_m'] as num?)?.toDouble() ?? 0,
      geometry: points,
      media: (json['media'] as List<dynamic>? ?? []).cast<String>(),
      details: Map<String, dynamic>.from(json['details'] as Map? ?? {}),
      synced: true,
    );
  }
}
