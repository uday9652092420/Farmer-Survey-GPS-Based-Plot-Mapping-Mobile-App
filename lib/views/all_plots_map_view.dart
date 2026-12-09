import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';

import '../models/farmer.dart';
import '../models/geo_point.dart';
import '../models/plot.dart';

class AllPlotsMapView extends StatefulWidget {
  const AllPlotsMapView({super.key});

  @override
  State<AllPlotsMapView> createState() => _AllPlotsMapViewState();
}

class _AllPlotsMapViewState extends State<AllPlotsMapView> {
  late final Farmer farmer;
  final colors = const [
    Color(0xFF2F8051),
    Color(0xFF3276B1),
    Color(0xFFBE6B2D),
    Color(0xFF8557A8),
    Color(0xFFC14855),
    Color(0xFF348B8A),
  ];

  @override
  void initState() {
    super.initState();
    farmer = Get.arguments as Farmer;
  }

  @override
  Widget build(BuildContext context) {
    final allPoints = farmer.plots.expand((plot) => plot.geometry).toList();
    final center = allPoints.isEmpty
        ? const LatLng(20.5937, 78.9629)
        : LatLng(allPoints.first.latitude, allPoints.first.longitude);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Farmer plot map'),
        actions: [
          IconButton(
            tooltip: 'Export GeoJSON',
            onPressed: _exportGeoJson,
            icon: const Icon(Icons.file_download_outlined),
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(initialCenter: center, initialZoom: 15),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.farmer_survey',
              ),
              PolygonLayer(
                polygons: [
                  for (var index = 0; index < farmer.plots.length; index++)
                    if (farmer.plots[index].geometry.length >= 3)
                      Polygon(
                        points: farmer.plots[index].geometry
                            .map((point) =>
                                LatLng(point.latitude, point.longitude))
                            .toList(),
                        color: colors[index % colors.length]
                            .withValues(alpha: 0.28),
                        borderColor: colors[index % colors.length],
                        borderStrokeWidth: 3,
                      ),
                ],
              ),
              MarkerLayer(
                markers: [
                  for (var index = 0; index < farmer.plots.length; index++)
                    if (farmer.plots[index].geometry.isNotEmpty)
                      Marker(
                        point: _center(farmer.plots[index].geometry),
                        width: 118,
                        height: 44,
                        child: GestureDetector(
                          onTap: () => _showPlot(farmer.plots[index]),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: colors[index % colors.length],
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: const [
                                BoxShadow(color: Colors.black26, blurRadius: 4)
                              ],
                            ),
                            child: Text(farmer.plots[index].plotId,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ),
                ],
              ),
            ],
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 14,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                    '${farmer.fullName} · ${farmer.plots.length} plots · Tap a plot label for details',
                    textAlign: TextAlign.center),
              ),
            ),
          ),
        ],
      ),
    );
  }

  LatLng _center(List<GeoPoint> points) => LatLng(
        points.map((point) => point.latitude).reduce((a, b) => a + b) /
            points.length,
        points.map((point) => point.longitude).reduce((a, b) => a + b) /
            points.length,
      );

  void _showPlot(Plot plot) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(plot.plotId,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 18)),
              Text(
                  '${plot.cropType.isEmpty ? 'Crop not set' : plot.cropType} · ${formatArea(plot.areaSqM)}'),
              Text(
                  'Survey number: ${plot.surveyNumber.isEmpty ? 'Not set' : plot.surveyNumber}'),
              Text(
                  'Ownership: ${plot.ownership.isEmpty ? 'Not set' : plot.ownership}'),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _exportGeoJson() async {
    try {
      final collection = {
        'type': 'FeatureCollection',
        'features':
            farmer.plots.where((plot) => plot.geometry.length >= 3).map((plot) {
          final coordinates = plot.geometry
              .map((point) => [point.longitude, point.latitude])
              .toList();
          coordinates.add(coordinates.first);
          return {
            'type': 'Feature',
            'geometry': {
              'type': 'Polygon',
              'coordinates': [coordinates]
            },
            'properties': {
              'plotId': plot.plotId,
              'farmerId': farmer.farmerId,
              'surveyNumber': plot.surveyNumber,
              'cropType': plot.cropType,
              'areaSqM': plot.areaSqM,
            },
          };
        }).toList(),
      };
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/${farmer.farmerId}_plots.geojson');
      await file.writeAsString(
          const JsonEncoder.withIndent('  ').convert(collection));
      Get.snackbar('GeoJSON exported', 'Saved to ${file.path}');
    } catch (error) {
      Get.snackbar('Export failed', error.toString());
    }
  }
}
