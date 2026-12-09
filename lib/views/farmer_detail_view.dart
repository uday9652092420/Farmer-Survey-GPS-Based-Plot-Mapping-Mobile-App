import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/app_routes.dart';
import '../controllers/farmer_detail_controller.dart';
import '../models/plot.dart';

class FarmerDetailView extends GetView<FarmerDetailController> {
  const FarmerDetailView({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
        final farmer = controller.farmer.value;
        if (controller.isLoading.value) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (farmer == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Farmer not found on this device.')),
          );
        }
        return Scaffold(
          appBar: AppBar(
              title: Text(farmer.fullName, overflow: TextOverflow.ellipsis)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(farmer.farmerId,
                          style: const TextStyle(
                              color: Color(0xFF37784E),
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      _InfoRow(
                          Icons.phone_outlined,
                          farmer.phone.isEmpty
                              ? 'No phone number'
                              : farmer.phone),
                      _InfoRow(
                          Icons.location_on_outlined,
                          [farmer.village, farmer.district, farmer.state]
                              .where((part) => part.isNotEmpty)
                              .join(', ')),
                      _InfoRow(Icons.agriculture_outlined,
                          '${farmer.plots.length} plots recorded'),
                      if (farmer.surveyAnswers['gps'] case final String gps
                          when gps.isNotEmpty)
                        _InfoRow(Icons.my_location, gps),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  const Expanded(
                    child: Text('Agricultural plots',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 18)),
                  ),
                  if (farmer.plots.isNotEmpty)
                    IconButton(
                      tooltip: 'View all plots',
                      onPressed: () =>
                          Get.toNamed(AppRoutes.allPlotsMap, arguments: farmer),
                      icon: const Icon(Icons.map_outlined),
                    ),
                ],
              ),
              if (farmer.plots.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child:
                      Center(child: Text('No plots added to this farmer yet.')),
                )
              else
                ...farmer.plots.map((plot) => _PlotCard(
                      plot: plot,
                      onEdit: () async {
                        await Get.toNamed(AppRoutes.plotMap, arguments: {
                          'farmerId': farmer.farmerId,
                          'plot': plot
                        });
                        await controller.reload();
                      },
                      onDelete: () => _deletePlot(context, plot),
                    )),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () =>
                    Get.toNamed(AppRoutes.allPlotsMap, arguments: farmer),
                icon: const Icon(Icons.file_download_outlined),
                label: const Text('View / export farmer GeoJSON'),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () async {
              await Get.toNamed(AppRoutes.plotMap,
                  arguments: {'farmerId': farmer.farmerId});
              await controller.reload();
            },
            icon: const Icon(Icons.add_location_alt_outlined),
            label: const Text('Add plot'),
          ),
        );
      });

  Future<void> _deletePlot(BuildContext context, Plot plot) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete plot?'),
        content: Text('Plot ${plot.plotId} will be removed from this device.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.repository.deletePlot(plot.plotId);
      await controller.reload();
    }
  }
}

class _PlotCard extends StatelessWidget {
  const _PlotCard(
      {required this.plot, required this.onEdit, required this.onDelete});

  final Plot plot;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: ListTile(
          onTap: onEdit,
          leading: const CircleAvatar(
            backgroundColor: Color(0xFFE7F1E8),
            child: Icon(Icons.crop_square, color: Color(0xFF34764D)),
          ),
          title: Text(plot.plotId,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(
              '${plot.cropType.isEmpty ? 'Crop not set' : plot.cropType} · ${plot.surveyNumber.isEmpty ? 'No survey number' : plot.surveyNumber}\n${plot.areaSqM.toStringAsFixed(0)} m² · ${plot.geometry.length} boundary points'),
          isThreeLine: true,
          trailing: PopupMenuButton<String>(
            onSelected: (value) => value == 'delete' ? onDelete() : onEdit(),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit / remap')),
              PopupMenuItem(value: 'delete', child: Text('Delete plot')),
            ],
          ),
        ),
      );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 7),
        child: Row(
          children: [
            Icon(icon, size: 18, color: Colors.grey.shade600),
            const SizedBox(width: 8),
            Expanded(child: Text(text.isEmpty ? 'Location not set' : text)),
          ],
        ),
      );
}
