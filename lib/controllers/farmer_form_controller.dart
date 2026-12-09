import 'package:get/get.dart';

import '../models/farmer.dart';
import '../services/farmer_repository.dart';

class FarmerFormController extends GetxController {
  FarmerFormController(this.repository);

  final FarmerRepository repository;
  final fullName = ''.obs;
  final phone = ''.obs;
  final village = ''.obs;
  final district = ''.obs;
  final stateName = ''.obs;
  final householdMembers = ''.obs;
  final farmSize = ''.obs;
  final selectedGender = ''.obs;
  final ownsLivestock = false.obs;
  final crops = <String>[].obs;
  final sowingDate = ''.obs;
  final visitTime = ''.obs;
  final imagePath = ''.obs;
  final videoPath = ''.obs;
  final audioPath = ''.obs;
  final documentPath = ''.obs;
  final signaturePath = ''.obs;
  final gpsText = ''.obs;
  final isSaving = false.obs;
  final Farmer? existing =
      Get.arguments is Farmer ? Get.arguments as Farmer : null;

  @override
  void onInit() {
    super.onInit();
    final farmer = existing;
    if (farmer == null) return;
    fullName.value = farmer.fullName;
    phone.value = farmer.phone;
    village.value = farmer.village;
    district.value = farmer.district;
    stateName.value = farmer.state;
    householdMembers.value =
        farmer.surveyAnswers['householdMembers'] as String? ?? '';
    farmSize.value = farmer.surveyAnswers['farmSize'] as String? ?? '';
    selectedGender.value = farmer.surveyAnswers['gender'] as String? ?? '';
    ownsLivestock.value =
        farmer.surveyAnswers['ownsLivestock'] as bool? ?? false;
    crops.assignAll(
        (farmer.surveyAnswers['crops'] as List<dynamic>? ?? []).cast<String>());
    sowingDate.value = farmer.surveyAnswers['sowingDate'] as String? ?? '';
    visitTime.value = farmer.surveyAnswers['visitTime'] as String? ?? '';
    imagePath.value = farmer.surveyAnswers['imagePath'] as String? ?? '';
    videoPath.value = farmer.surveyAnswers['videoPath'] as String? ?? '';
    audioPath.value = farmer.surveyAnswers['audioPath'] as String? ?? '';
    documentPath.value = farmer.surveyAnswers['documentPath'] as String? ?? '';
    signaturePath.value = farmer.signatureUrl ?? '';
    gpsText.value = farmer.surveyAnswers['gps'] as String? ?? '';
  }

  Future<Farmer> save() async {
    if (fullName.value.trim().isEmpty) {
      throw Exception('Farmer name is required.');
    }
    isSaving.value = true;
    try {
      final farmer = Farmer(
        farmerId: existing?.farmerId ?? repository.newFarmerId(),
        fullName: fullName.value.trim(),
        phone: phone.value.trim(),
        village: village.value.trim(),
        district: district.value.trim(),
        state: stateName.value.trim(),
        surveyAnswers: {
          'gender': selectedGender.value,
          'ownsLivestock': ownsLivestock.value,
          'householdMembers': householdMembers.value,
          'farmSize': farmSize.value,
          'crops': crops.toList(),
          'sowingDate': sowingDate.value,
          'visitTime': visitTime.value,
          'imagePath': imagePath.value,
          'videoPath': videoPath.value,
          'audioPath': audioPath.value,
          'documentPath': documentPath.value,
          'gps': gpsText.value,
        },
        media: [
          imagePath.value,
          videoPath.value,
          audioPath.value,
          documentPath.value,
        ].where((path) => path.isNotEmpty).toList(),
        signatureUrl: signaturePath.value.isEmpty ? null : signaturePath.value,
      );
      await repository.saveFarmer(farmer);
      return farmer;
    } finally {
      isSaving.value = false;
    }
  }
}
