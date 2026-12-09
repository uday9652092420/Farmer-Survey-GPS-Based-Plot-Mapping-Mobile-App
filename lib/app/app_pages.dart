import 'package:get/get.dart';

import '../controllers/farmer_detail_controller.dart';
import '../controllers/farmer_form_controller.dart';
import '../controllers/home_controller.dart';
import '../controllers/plot_map_controller.dart';
import '../models/plot.dart';
import '../services/farmer_repository.dart';
import '../views/all_plots_map_view.dart';
import '../views/farmer_detail_view.dart';
import '../views/farmer_form_view.dart';
import '../views/home_view.dart';
import '../views/plot_map_view.dart';
import 'app_routes.dart';

class AppPages {
  static final pages = <GetPage>[
    GetPage(
      name: AppRoutes.home,
      page: () => const HomeView(),
      binding:
          BindingsBuilder(() => Get.lazyPut(() => HomeController(Get.find()))),
    ),
    GetPage(
      name: AppRoutes.farmerForm,
      page: () => const FarmerFormView(),
      binding: BindingsBuilder(
          () => Get.lazyPut(() => FarmerFormController(Get.find()))),
    ),
    GetPage(
      name: AppRoutes.farmerDetail,
      page: () => const FarmerDetailView(),
      binding: BindingsBuilder(() {
        Get.put(FarmerDetailController(
          Get.find<FarmerRepository>(),
          Get.arguments as String,
        ));
      }),
    ),
    GetPage(
      name: AppRoutes.plotMap,
      page: () => const PlotMapView(),
      binding: BindingsBuilder(() {
        final arguments = Get.arguments as Map<String, dynamic>;
        Get.put(PlotMapController(
          Get.find<FarmerRepository>(),
          arguments['farmerId'] as String,
          arguments['plot'] as Plot?,
        ));
      }),
    ),
    GetPage(name: AppRoutes.allPlotsMap, page: () => const AllPlotsMapView()),
  ];
}
