import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:signature/signature.dart';

import '../controllers/farmer_form_controller.dart';
import '../models/farmer.dart';

class FarmerFormView extends GetView<FarmerFormController> {
  const FarmerFormView({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(
                controller.existing == null ? 'Farmer survey' : 'Edit survey')),
        body: Form(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
            children: [
              const _SectionHeader(
                  'Farmer profile', 'Basic contact and location details'),
              _textField(
                  'Full name *', controller.fullName.value, controller.fullName,
                  icon: Icons.person_outline),
              _textField(
                  'Phone number', controller.phone.value, controller.phone,
                  keyboardType: TextInputType.phone,
                  icon: Icons.phone_outlined),
              Row(
                children: [
                  Expanded(
                      child: _textField('Village', controller.village.value,
                          controller.village)),
                  const SizedBox(width: 10),
                  Expanded(
                      child: _textField('District', controller.district.value,
                          controller.district)),
                ],
              ),
              _textField('State / region', controller.stateName.value,
                  controller.stateName),
              const SizedBox(height: 12),
              const _SectionHeader('Farm survey',
                  'Questions can be expanded as your program grows'),
              Obx(() => DropdownButtonFormField<String>(
                    initialValue: controller.selectedGender.value.isEmpty
                        ? null
                        : controller.selectedGender.value,
                    decoration:
                        const InputDecoration(labelText: 'Farmer gender'),
                    items: const ['Woman', 'Man', 'Prefer not to say']
                        .map((item) =>
                            DropdownMenuItem(value: item, child: Text(item)))
                        .toList(),
                    onChanged: (value) =>
                        controller.selectedGender.value = value ?? '',
                  )),
              const SizedBox(height: 12),
              const Text('Main crops grown',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              Obx(() => Wrap(
                    spacing: 4,
                    children: [
                      'Rice',
                      'Wheat',
                      'Maize',
                      'Pulses',
                      'Vegetables',
                      'Other'
                    ]
                        .map((crop) => FilterChip(
                              label: Text(crop),
                              selected: controller.crops.contains(crop),
                              onSelected: (selected) {
                                selected
                                    ? controller.crops.add(crop)
                                    : controller.crops.remove(crop);
                              },
                            ))
                        .toList(),
                  )),
              Obx(() => RadioGroup<bool>(
                    groupValue: controller.ownsLivestock.value,
                    onChanged: (value) {
                      if (value != null) controller.ownsLivestock.value = value;
                    },
                    child: const Column(
                      children: [
                        RadioListTile<bool>(
                          contentPadding: EdgeInsets.zero,
                          title: Text('Owns livestock'),
                          value: true,
                        ),
                        RadioListTile<bool>(
                          contentPadding: EdgeInsets.zero,
                          title: Text('No livestock'),
                          value: false,
                        ),
                      ],
                    ),
                  )),
              Row(
                children: [
                  Expanded(
                      child: _textField(
                          'Household members',
                          controller.householdMembers.value,
                          controller.householdMembers,
                          keyboardType: TextInputType.number,
                          icon: Icons.groups_outlined)),
                  const SizedBox(width: 10),
                  Expanded(
                      child: _textField('Farm size (acres)',
                          controller.farmSize.value, controller.farmSize,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          icon: Icons.landscape_outlined)),
                ],
              ),
              Obx(() => _actionTile(
                    icon: Icons.event_outlined,
                    title: controller.sowingDate.value.isEmpty
                        ? 'Select sowing date'
                        : 'Sowing date: ${controller.sowingDate.value}',
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                        initialDate: DateTime.now(),
                      );
                      if (date != null) {
                        controller.sowingDate.value =
                            '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
                      }
                    },
                  )),
              Obx(() => _actionTile(
                    icon: Icons.schedule_outlined,
                    title: controller.visitTime.value.isEmpty
                        ? 'Select preferred visit time'
                        : 'Visit time: ${controller.visitTime.value}',
                    onTap: () async {
                      final time = await showTimePicker(
                          context: context, initialTime: TimeOfDay.now());
                      if (context.mounted && time != null) {
                        controller.visitTime.value = time.format(context);
                      }
                    },
                  )),
              const SizedBox(height: 12),
              const _SectionHeader('Field evidence',
                  'Captured files are stored with this survey'),
              Obx(() => _actionTile(
                    icon: Icons.camera_alt_outlined,
                    title: controller.imagePath.value.isEmpty
                        ? 'Capture farmer / field photo'
                        : 'Photo added',
                    subtitle: controller.imagePath.value,
                    onTap: () => _captureImage(context),
                  )),
              Obx(() => _actionTile(
                    icon: Icons.videocam_outlined,
                    title: controller.videoPath.value.isEmpty
                        ? 'Record short video'
                        : 'Video added',
                    subtitle: controller.videoPath.value,
                    onTap: () => _captureVideo(),
                  )),
              Obx(() => AudioCaptureButton(
                    initialPath: controller.audioPath.value,
                    onRecorded: (path) => controller.audioPath.value = path,
                  )),
              Obx(() => _actionTile(
                    icon: Icons.attach_file,
                    title: controller.documentPath.value.isEmpty
                        ? 'Attach document'
                        : 'Document added',
                    subtitle: controller.documentPath.value,
                    onTap: () async {
                      final result = await FilePicker.platform.pickFiles();
                      if (result?.files.single.path case final filePath?) {
                        controller.documentPath.value = filePath;
                      }
                    },
                  )),
              Obx(() => _actionTile(
                    icon: Icons.my_location,
                    title: controller.gpsText.value.isEmpty
                        ? 'Capture current GPS location'
                        : 'GPS: ${controller.gpsText.value}',
                    onTap: _captureLocation,
                  )),
              Obx(() => _actionTile(
                    icon: Icons.draw_outlined,
                    title: controller.signaturePath.value.isEmpty
                        ? 'Collect digital signature'
                        : 'Signature saved',
                    onTap: () => _showSignature(context),
                  )),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: controller.isSaving.value ? null : () => _save(context),
            icon: const Icon(Icons.save_outlined),
            label: Text(controller.existing == null
                ? 'Save farmer survey'
                : 'Update survey'),
          ),
        ),
      );

  Widget _textField(
    String label,
    String initial,
    RxString value, {
    TextInputType? keyboardType,
    IconData? icon,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextFormField(
          initialValue: initial,
          keyboardType: keyboardType,
          decoration: InputDecoration(
              labelText: label, prefixIcon: icon == null ? null : Icon(icon)),
          onChanged: (text) => value.value = text,
        ),
      );

  Widget _actionTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    String? subtitle,
  }) =>
      Card(
        margin: const EdgeInsets.only(bottom: 7),
        child: ListTile(
          onTap: onTap,
          leading: Icon(icon, color: const Color(0xFF34764D)),
          title: Text(title,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          subtitle: subtitle == null || subtitle.isEmpty
              ? null
              : Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: const Icon(Icons.chevron_right),
        ),
      );

  Future<void> _captureImage(BuildContext context) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from device'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final image =
        await ImagePicker().pickImage(source: source, imageQuality: 75);
    if (image != null) controller.imagePath.value = image.path;
  }

  Future<void> _captureVideo() async {
    final video = await ImagePicker().pickVideo(
        source: ImageSource.camera, maxDuration: const Duration(minutes: 2));
    if (video != null) controller.videoPath.value = video.path;
  }

  Future<void> _captureLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception('Turn on device location to capture GPS.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Location access is required.');
      }
      final position = await Geolocator.getCurrentPosition();
      controller.gpsText.value =
          '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}';
    } catch (error) {
      Get.snackbar('Could not capture location',
          error.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _showSignature(BuildContext context) async {
    final signature = SignatureController(
      penStrokeWidth: 3,
      penColor: Colors.black,
      exportBackgroundColor: Colors.white,
    );
    final savedPath = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Farmer signature',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              Container(
                height: 220,
                decoration:
                    BoxDecoration(border: Border.all(color: Colors.black12)),
                child: Signature(
                    controller: signature, backgroundColor: Colors.white),
              ),
              Row(
                children: [
                  TextButton(
                      onPressed: signature.clear, child: const Text('Clear')),
                  const Spacer(),
                  FilledButton(
                    onPressed: () async {
                      if (signature.isEmpty) return;
                      final bytes = await signature.toPngBytes();
                      if (bytes == null) return;
                      final dir = await getApplicationDocumentsDirectory();
                      final file = File(
                          '${dir.path}/signature_${DateTime.now().millisecondsSinceEpoch}.png');
                      await file.writeAsBytes(bytes);
                      if (context.mounted) Navigator.pop(context, file.path);
                    },
                    child: const Text('Save signature'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    signature.dispose();
    if (savedPath != null) controller.signaturePath.value = savedPath;
  }

  Future<void> _save(BuildContext context) async {
    try {
      final Farmer farmer = await controller.save();
      if (context.mounted) Navigator.pop(context, farmer);
    } catch (error) {
      Get.snackbar(
          'Survey not saved', error.toString().replaceFirst('Exception: ', ''));
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title, this.subtitle);

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text(subtitle,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
          ],
        ),
      );
}

class AudioCaptureButton extends StatefulWidget {
  const AudioCaptureButton(
      {required this.onRecorded, this.initialPath = '', super.key});

  final ValueChanged<String> onRecorded;
  final String initialPath;

  @override
  State<AudioCaptureButton> createState() => _AudioCaptureButtonState();
}

class _AudioCaptureButtonState extends State<AudioCaptureButton> {
  final AudioRecorder _recorder = AudioRecorder();
  bool _recording = false;
  String _path = '';

  @override
  void initState() {
    super.initState();
    _path = widget.initialPath;
  }

  @override
  void dispose() {
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    try {
      if (_recording) {
        final path = await _recorder.stop();
        if (path != null) {
          setState(() {
            _path = path;
            _recording = false;
          });
          widget.onRecorded(path);
        }
        return;
      }
      if (!await _recorder.hasPermission()) {
        throw Exception('Microphone permission is required.');
      }
      final dir = await getApplicationDocumentsDirectory();
      final path =
          '${dir.path}/survey_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc),
          path: path);
      setState(() => _recording = true);
    } catch (error) {
      Get.snackbar('Audio recording failed',
          error.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 7),
        child: ListTile(
          leading: Icon(
              _recording ? Icons.stop_circle_outlined : Icons.mic_none,
              color: _recording ? Colors.red : const Color(0xFF34764D)),
          title: Text(
              _recording
                  ? 'Recording audio… tap to finish'
                  : _path.isEmpty
                      ? 'Record audio note'
                      : 'Audio note saved',
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          subtitle: _path.isEmpty
              ? null
              : Text(_path, maxLines: 1, overflow: TextOverflow.ellipsis),
          onTap: _toggle,
          trailing: const Icon(Icons.chevron_right),
        ),
      );
}
