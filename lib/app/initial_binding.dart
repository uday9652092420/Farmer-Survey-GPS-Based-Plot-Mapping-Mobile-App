import 'package:get/get.dart';

import '../services/api_service.dart';
import '../services/farmer_repository.dart';
import '../services/local_database.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<LocalDatabase>(LocalDatabase.new, fenix: true);
    Get.lazyPut<ApiService>(ApiService.new, fenix: true);
    Get.lazyPut<FarmerRepository>(
      () => FarmerRepository(Get.find<LocalDatabase>(), Get.find<ApiService>()),
      fenix: true,
    );
  }
}
