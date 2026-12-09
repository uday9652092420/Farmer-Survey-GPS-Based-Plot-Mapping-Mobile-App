import 'dart:async';

import 'package:get/get.dart';

import '../models/farmer.dart';
import '../services/farmer_repository.dart';

class HomeController extends GetxController {
  HomeController(this.repository);

  final FarmerRepository repository;
  final farmers = <Farmer>[].obs;
  final isLoading = true.obs;
  final isSyncing = false.obs;
  final syncMessage = 'Saved on this device'.obs;
  Timer? _syncTimer;

  @override
  void onInit() {
    super.onInit();
    loadFarmers().then((_) => syncNow());
    _syncTimer = Timer.periodic(const Duration(seconds: 30), (_) => syncNow());
  }

  @override
  void onClose() {
    _syncTimer?.cancel();
    super.onClose();
  }

  Future<void> loadFarmers() async {
    isLoading.value = true;
    try {
      farmers.assignAll(await repository.getFarmers());
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> syncNow() async {
    if (isSyncing.value) return;
    isSyncing.value = true;
    try {
      final count = await repository.syncPending();
      if (count == null) {
        syncMessage.value = 'Offline — saved on this device';
        return;
      }
      syncMessage.value =
          count == 0 ? 'All changes synced' : 'Synced $count farmer(s)';
      await loadFarmers();
    } catch (error) {
      syncMessage.value =
          'Sync pending: ${error.toString().replaceFirst('Exception: ', '')}';
    } finally {
      isSyncing.value = false;
    }
  }

  Future<void> removeFarmer(String id) async {
    await repository.deleteFarmer(id);
    await loadFarmers();
  }
}
