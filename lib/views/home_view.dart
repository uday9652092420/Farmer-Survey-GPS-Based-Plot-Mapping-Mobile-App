import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/app_routes.dart';
import '../controllers/home_controller.dart';
import '../models/farmer.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('FieldSurvey',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              Text('Farmer & plot registry', style: TextStyle(fontSize: 12)),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Sync now',
              onPressed: controller.syncNow,
              icon: const Icon(Icons.sync),
            ),
          ],
        ),
        body: Obx(() => RefreshIndicator(
              onRefresh: controller.loadFarmers,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
                children: [
                  _WelcomeCard(onNewFarmer: () async {
                    await Get.toNamed(AppRoutes.farmerForm);
                    await controller.loadFarmers();
                  }),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _MetricCard(
                          label: 'Farmers',
                          value: '${controller.farmers.length}',
                          icon: Icons.people_alt_outlined,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _MetricCard(
                          label: 'Plots mapped',
                          value:
                              '${controller.farmers.fold<int>(0, (count, farmer) => count + farmer.plots.length)}',
                          icon: Icons.map_outlined,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Recent farmers',
                            style: TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 18)),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          await Get.toNamed(AppRoutes.farmerForm);
                          await controller.loadFarmers();
                        },
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Add'),
                      ),
                    ],
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          controller.syncMessage.value == 'All changes synced'
                              ? Icons.cloud_done_outlined
                              : Icons.cloud_off_outlined,
                          size: 18,
                          color: const Color(0xFF557660),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(controller.syncMessage.value,
                                style: const TextStyle(fontSize: 12))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (controller.isLoading.value)
                    const Center(
                        child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(),
                    ))
                  else if (controller.farmers.isEmpty)
                    const _EmptyFarmers()
                  else
                    ...controller.farmers.map((farmer) => _FarmerCard(
                          farmer: farmer,
                          onTap: () async {
                            await Get.toNamed(AppRoutes.farmerDetail,
                                arguments: farmer.farmerId);
                            await controller.loadFarmers();
                          },
                          onDelete: () => _confirmDelete(context, farmer),
                          onEdit: () async {
                            await Get.toNamed(AppRoutes.farmerForm,
                                arguments: farmer);
                            await controller.loadFarmers();
                          },
                        )),
                ],
              ),
            )),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () async {
            await Get.toNamed(AppRoutes.farmerForm);
            await controller.loadFarmers();
          },
          icon: const Icon(Icons.person_add_alt_1),
          label: const Text('New survey'),
        ),
      );

  Future<void> _confirmDelete(BuildContext context, Farmer farmer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete farmer?'),
        content: Text('This removes ${farmer.fullName} and their local plots.'),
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
    if (confirmed == true) await controller.removeFarmer(farmer.farmerId);
  }
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({required this.onNewFarmer});

  final VoidCallback onNewFarmer;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            colors: [Color(0xFF1F6846), Color(0xFF428858)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Good fieldwork starts here',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  const Text(
                      'Collect farmer details and map every plot, online or offline.',
                      style: TextStyle(color: Colors.white70, height: 1.4)),
                  const SizedBox(height: 16),
                  FilledButton.tonalIcon(
                    onPressed: onNewFarmer,
                    icon: const Icon(Icons.add),
                    label: const Text('Start survey'),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            const Icon(Icons.agriculture, color: Colors.white24, size: 72),
          ],
        ),
      );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard(
      {required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: const Color(0xFF36764E)),
              const SizedBox(height: 14),
              Text(value,
                  style: const TextStyle(
                      fontSize: 25, fontWeight: FontWeight.w800)),
              Text(label,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
            ],
          ),
        ),
      );
}

class _FarmerCard extends StatelessWidget {
  const _FarmerCard(
      {required this.farmer,
      required this.onTap,
      required this.onDelete,
      required this.onEdit});

  final Farmer farmer;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final Future<void> Function() onEdit;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: ListTile(
          onTap: onTap,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          leading: CircleAvatar(
            backgroundColor: const Color(0xFFE7F1E8),
            child: Text(
                farmer.fullName.isEmpty
                    ? '?'
                    : farmer.fullName[0].toUpperCase(),
                style: const TextStyle(
                    color: Color(0xFF276443), fontWeight: FontWeight.bold)),
          ),
          title: Text(farmer.fullName,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('${farmer.farmerId}  ·  ${farmer.plots.length} plots'
              '${farmer.village.isEmpty ? '' : '  ·  ${farmer.village}'}'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                  farmer.synced
                      ? Icons.cloud_done
                      : Icons.cloud_upload_outlined,
                  size: 19,
                  color: farmer.synced ? Colors.green : Colors.orange),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    onEdit();
                  }
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit survey')),
                  PopupMenuItem(value: 'delete', child: Text('Delete farmer')),
                ],
              ),
            ],
          ),
        ),
      );
}

class _EmptyFarmers extends StatelessWidget {
  const _EmptyFarmers();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 44),
        child: Column(
          children: [
            Icon(Icons.agriculture_outlined,
                size: 56, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            const Text('No surveys yet',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Create a farmer profile to get started.',
                style: TextStyle(color: Colors.grey.shade600)),
          ],
        ),
      );
}
