import 'package:flutter_test/flutter_test.dart';
import 'package:farmer_survey/models/farmer.dart';
import 'package:farmer_survey/models/geo_point.dart';
import 'package:farmer_survey/models/plot.dart';

void main() {
  group('polygonAreaSquareMeters', () {
    test('calculates a small square boundary in square metres', () {
      const points = [
        GeoPoint(0, 0),
        GeoPoint(0, 0.0009),
        GeoPoint(0.0009, 0.0009),
        GeoPoint(0.0009, 0),
      ];

      expect(polygonAreaSquareMeters(points), closeTo(10000, 250));
    });

    test('returns zero until three boundary points exist', () {
      expect(
          polygonAreaSquareMeters(const [GeoPoint(1, 1), GeoPoint(1, 2)]), 0);
    });
  });

  test('restores a plot GeoJSON polygon without the closing duplicate point',
      () {
    final plot = Plot.fromApiJson({
      'plot_id': 'PLOT-1',
      'farmer_id': 'FARM-1',
      'area_sq_m': 100,
      'geometry': {
        'type': 'Polygon',
        'coordinates': [
          [
            [12.0, 40.0],
            [12.001, 40.0],
            [12.001, 40.001],
            [12.0, 40.0],
          ],
        ],
      },
    });

    expect(plot.geometry, hasLength(3));
    expect(plot.geometry.first.latitude, 40);
    expect(plot.geometry.first.longitude, 12);
  });

  test('restores nested plots in a farmer API response', () {
    final farmer = Farmer.fromApiJson({
      'farmer_id': 'FARM-1',
      'full_name': 'Asha',
      'survey_answers': {
        'crops': ['Rice']
      },
      'media': [],
      'plots': [
        {
          'plot_id': 'PLOT-1',
          'farmer_id': 'FARM-1',
          'area_sq_m': 0,
          'media': [],
          'details': {},
        },
      ],
    });

    expect(farmer.fullName, 'Asha');
    expect(farmer.plots.single.plotId, 'PLOT-1');
    expect(farmer.synced, isTrue);
  });
}
