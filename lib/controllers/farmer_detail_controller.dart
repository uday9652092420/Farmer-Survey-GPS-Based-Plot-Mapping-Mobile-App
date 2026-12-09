import 'package:get/get.dart';

import '../models/farmer.dart';
import '../services/farmer_repository.dart';

class FarmerDetailController extends GetxController {
  FarmerDetailController(this.repository, this.farmerId);

  final FarmerRepository repository;
  final String farmerId;
  final farmer = Rxn<Farmer>();
  final isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    reload();
  }

  Future<void> reload() async {
    isLoading.value = true;
    try {
      farmer.value = await repository.getFarmer(farmerId);
    } finally {
      isLoading.value = false;
    }
  }
}
