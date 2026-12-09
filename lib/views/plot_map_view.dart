import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';

import '../controllers/plot_map_controller.dart';
import '../models/geo_point.dart';

class PlotMapView extends GetView<PlotMapController> {
  const PlotMapView({super.key});

  @override
  Widget build(BuildContext context) => _PlotMapScreen(controller: controller);
}

class _PlotMapScreen extends StatefulWidget {
  const _PlotMapScreen({required this.controller});

  final PlotMapController controller;

  @override
  State<_PlotMapScreen> createState() => _PlotMapScreenState();
}

class _PlotMapScreenState extends State<_PlotMapScreen> {
  late final TextEditingController surveyNumber;
  late final TextEditingController ownership;
  late final TextEditingController crop;
  late final TextEditingController irrigation;
  late final TextEditingController soil;
  late final TextEditingController otherDetails;
  final media = <String>[];
  final color = const Color(0xFF28734A);

  PlotMapController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    final plot = controller.existing;
    surveyNumber = TextEditingController(text: plot?.surveyNumber);
    ownership = TextEditingController(text: plot?.ownership);
    crop = TextEditingController(text: plot?.cropType);
    irrigation = TextEditingController(text: plot?.irrigationSource);
    soil = TextEditingController(text: plot?.soilType);
    otherDetails =
        TextEditingController(text: plot?.details['notes'] as String?);
    media.addAll(plot?.media ?? []);
  }

  @override
  void dispose() {
    surveyNumber.dispose();
    ownership.dispose();
    crop.dispose();
    irrigation.dispose();
    soil.dispose();
    otherDetails.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(controller.existing == null
              ? 'Map new plot'
              : 'Edit plot boundary'),
          actions: [
            IconButton(
              tooltip: 'Satellite / standard',
              onPressed: () => controller.isSatellite.toggle(),
              icon: const Icon(Icons.satellite_alt_outlined),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              flex: 5,
              child: Stack(
                children: [
                  Obx(() {
                    final center = controller.points.isEmpty
                        ? const LatLng(20.5937, 78.9629)
                        : LatLng(controller.points.first.latitude,
                            controller.points.first.longitude);
                    return FlutterMap(
                      mapController: controller.mapController,
                      options: MapOptions(
                        initialCenter: center,
                        initialZoom: 16,
                        minZoom: 3,
                        maxZoom: 19,
                        onTap: (_, point) => controller.addMapPoint(point),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: controller.isSatellite.value
                              ? 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'
                              : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.example.farmer_survey',
                        ),
                        if (controller.points.length >= 3)
                          PolygonLayer(
                            polygons: [
                              Polygon(
                                points: controller.points
                                    .map((point) =>
                                        LatLng(point.latitude, point.longitude))
                                    .toList(),
                                color: const Color(0x55347C50),
                                borderColor: color,
                                borderStrokeWidth: 3,
                              ),
                            ],
                          ),
                        MarkerLayer(
                          markers: controller.points.indexed.map((entry) {
                            final (index, point) = entry;
                            return Marker(
                              point: LatLng(point.latitude, point.longitude),
                              width: 34,
                              height: 34,
                              child: CircleAvatar(
                                radius: 15,
                                backgroundColor: color,
                                child: Text('${index + 1}',
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 11)),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    );
                  }),
                  Positioned(
                    top: 12,
                    left: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12)),
                      child: const Text(
                          'Tap map to mark boundary points  ·  zoom with pinch',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12)),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Column(
                      children: [
                        FloatingActionButton.small(
                          heroTag: 'zoom_in',
                          onPressed: () {
                            final camera = controller.mapController.camera;
                            controller.mapController
                                .move(camera.center, camera.zoom + 1);
                          },
                          child: const Icon(Icons.add),
                        ),
                        const SizedBox(height: 6),
                        FloatingActionButton.small(
                          heroTag: 'zoom_out',
                          onPressed: () {
                            final camera = controller.mapController.camera;
                            controller.mapController
                                .move(camera.center, camera.zoom - 1);
                          },
                          child: const Icon(Icons.remove),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 12,
                    bottom: 12,
                    child: FloatingActionButton.small(
                      heroTag: 'current_location',
                      onPressed: _capturePoint,
                      child: const Icon(Icons.my_location),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 6,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
                children: [
                  Obx(() => Row(
                        children: [
                          const Icon(Icons.straighten,
                              color: Color(0xFF36764E)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(formatArea(controller.areaSqM),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800)),
                          ),
                          Text('${controller.points.length} points',
                              style: TextStyle(
                                  color: Colors.grey.shade600, fontSize: 12)),
                          IconButton(
                            tooltip: 'Undo point',
                            onPressed: controller.undoPoint,
                            icon: const Icon(Icons.undo),
                          ),
                        ],
                      )),
                  Obx(() {
                    if (controller.points.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    final point = controller.points.last;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Last GPS point: ${point.latitude.toStringAsFixed(6)}, ${point.longitude.toStringAsFixed(6)}',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 12,
                        ),
                      ),
                    );
                  }),
                  Obx(() => Row(
                        children: [
                          Expanded(
                            child: FilledButton.tonalIcon(
                              onPressed: controller.isTracking.value
                                  ? controller.isPaused.value
                                      ? () => _recordWalk(resume: true)
                                      : null
                                  : () => _recordWalk(),
                              icon: Icon(controller.isPaused.value
                                  ? Icons.play_arrow
                                  : Icons.directions_walk),
                              label: Text(controller.isTracking.value
                                  ? 'Resume walk'
                                  : 'Walk boundary'),
                            ),
                          ),
                          if (controller.isTracking.value) ...[
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                              onPressed: controller.isPaused.value
                                  ? null
                                  : controller.pauseWalk,
                              icon: const Icon(Icons.pause),
                            ),
                            IconButton.filled(
                              onPressed: controller.finishWalk,
                              icon: const Icon(Icons.stop),
                            ),
                          ],
                        ],
                      )),
                  const SizedBox(height: 10),
                  const Text('Plot information',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  _field(surveyNumber, 'Survey number'),
                  Row(
                    children: [
                      Expanded(child: _field(ownership, 'Ownership')),
                      const SizedBox(width: 8),
                      Expanded(child: _field(crop, 'Crop type')),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(child: _field(irrigation, 'Irrigation source')),
                      const SizedBox(width: 8),
                      Expanded(child: _field(soil, 'Soil type')),
                    ],
                  ),
                  _field(otherDetails, 'Other agricultural notes'),
                  OutlinedButton.icon(
                    onPressed: _attachMedia,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(media.isEmpty
                        ? 'Attach plot photo / video / document'
                        : '${media.length} plot file(s) attached'),
                  ),
                  const SizedBox(height: 6),
                  FilledButton.icon(
                    onPressed: _savePlot,
                    icon: const Icon(Icons.save_outlined),
                    label: Text(controller.existing == null
                        ? 'Save plot'
                        : 'Update plot'),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _field(TextEditingController textController, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: TextField(
          controller: textController,
          decoration: InputDecoration(labelText: label, isDense: true),
        ),
      );

  Future<void> _capturePoint() async {
    try {
      await controller.addCurrentLocation();
    } catch (error) {
      Get.snackbar('Could not capture GPS',
          error.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _recordWalk({bool resume = false}) async {
    try {
      await controller.startWalk(resume: resume);
    } catch (error) {
      Get.snackbar('GPS tracking unavailable',
          error.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _attachMedia() async {
    final result = await FilePicker.platform
        .pickFiles(type: FileType.any, allowMultiple: true);
    if (result != null) {
      setState(() => media
          .addAll(result.files.map((file) => file.path).whereType<String>()));
    }
  }

  Future<void> _savePlot() async {
    try {
      await controller.save(
        surveyNumber: surveyNumber.text.trim(),
        ownership: ownership.text.trim(),
        cropType: crop.text.trim(),
        irrigation: irrigation.text.trim(),
        soil: soil.text.trim(),
        media: media,
        details: {'notes': otherDetails.text.trim()},
      );
      Get.back();
      Get.snackbar('Plot saved',
          'Boundary and survey information are saved on this device.');
    } catch (error) {
      Get.snackbar(
          'Plot not saved', error.toString().replaceFirst('Exception: ', ''));
    }
  }
}
