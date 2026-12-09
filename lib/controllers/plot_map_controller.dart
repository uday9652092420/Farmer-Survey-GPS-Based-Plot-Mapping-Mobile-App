import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';

import '../models/geo_point.dart';
import '../models/plot.dart';
import '../services/farmer_repository.dart';

class PlotMapController extends GetxController {
  PlotMapController(this.repository, this.farmerId, [this.existing]);

  final FarmerRepository repository;
  final String farmerId;
  final Plot? existing;
  final MapController mapController = MapController();
  final points = <GeoPoint>[].obs;
  final isTracking = false.obs;
  final isPaused = false.obs;
  final isSatellite = false.obs;
  StreamSubscription<Position>? _positionSubscription;

  @override
  void onInit() {
    super.onInit();
    if (existing != null) points.assignAll(existing!.geometry);
  }

  double get areaSqM => polygonAreaSquareMeters(points);

  Future<void> addCurrentLocation() async {
    final position = await _getCurrentPosition();
    final point = GeoPoint(position.latitude, position.longitude);
    points.add(point);
    mapController.move(LatLng(point.latitude, point.longitude), 17);
  }

  void addMapPoint(LatLng point) =>
      points.add(GeoPoint(point.latitude, point.longitude));

  void undoPoint() {
    if (points.isNotEmpty) points.removeLast();
  }

  Future<void> startWalk({bool resume = false}) async {
    if (isTracking.value && !isPaused.value) return;
    await _positionSubscription?.cancel();
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      final requested = await Geolocator.requestPermission();
      if (requested == LocationPermission.denied ||
          requested == LocationPermission.deniedForever) {
        throw Exception(
            'Location permission is required to record a boundary.');
      }
    }
    isTracking.value = true;
    isPaused.value = false;
    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 3,
      ),
    ).listen(
      (position) => points.add(GeoPoint(position.latitude, position.longitude)),
      onError: (Object error) =>
          Get.snackbar('GPS tracking stopped', error.toString()),
    );
  }

  void pauseWalk() {
    _positionSubscription?.pause();
    isPaused.value = true;
  }

  Future<void> finishWalk() async {
    await _positionSubscription?.cancel();
    _positionSubscription = null;
    isTracking.value = false;
    isPaused.value = false;
  }

  Future<Position> _getCurrentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw Exception('Enable device location services and try again.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception('Location permission is required.');
    }
    return Geolocator.getCurrentPosition();
  }

  Future<Plot> save({
    required String surveyNumber,
    required String ownership,
    required String cropType,
    required String irrigation,
    required String soil,
    required List<String> media,
    required Map<String, dynamic> details,
  }) async {
    if (points.length < 3) {
      throw Exception('Mark at least three boundary points.');
    }
    await finishWalk();
    final plot = Plot(
      plotId: existing?.plotId ?? repository.newPlotId(),
      farmerId: farmerId,
      surveyNumber: surveyNumber,
      ownership: ownership,
      cropType: cropType,
      irrigationSource: irrigation,
      soilType: soil,
      areaSqM: areaSqM,
      geometry: points.toList(),
      media: media,
      details: details,
    );
    await repository.savePlot(plot);
    return plot;
  }

  @override
  void onClose() {
    _positionSubscription?.cancel();
    mapController.dispose();
    super.onClose();
  }
}
