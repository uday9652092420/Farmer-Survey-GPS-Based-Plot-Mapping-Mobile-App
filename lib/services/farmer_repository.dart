import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:uuid/uuid.dart';

import '../models/farmer.dart';
import '../models/plot.dart';
import 'api_service.dart';
import 'local_database.dart';

class FarmerRepository {
  FarmerRepository(this.database, this.api);

  final LocalDatabase database;
  final ApiService api;
  final Uuid _uuid = const Uuid();

  String newFarmerId() => 'FARM-${_uuid.v4().substring(0, 8).toUpperCase()}';
  String newPlotId() => 'PLOT-${_uuid.v4().substring(0, 8).toUpperCase()}';

  Future<List<Farmer>> getFarmers() => database.getFarmers();
  Future<Farmer?> getFarmer(String id) => database.getFarmer(id);
  Future<void> saveFarmer(Farmer farmer) => database.saveFarmer(farmer);
  Future<void> deleteFarmer(String id) => database.deleteFarmer(id);
  Future<void> savePlot(Plot plot) => database.savePlot(plot);
  Future<void> deletePlot(String id) => database.deletePlot(id);

  Future<int?> syncPending() async {
    final connection = await Connectivity().checkConnectivity();
    if (connection.contains(ConnectivityResult.none)) return null;
    final pending = await database.getPendingFarmers();
    final deletes = await database.getPendingDeletes();
    final count = pending.isEmpty && deletes.isEmpty
        ? 0
        : await api.syncFarmers(
            pending,
            deletedFarmerIds: deletes
                .where((item) => item['entity_type'] == 'farmer')
                .map((item) => item['entity_id'] as String)
                .toList(),
            deletedPlotIds: deletes
                .where((item) => item['entity_type'] == 'plot')
                .map((item) => item['entity_id'] as String)
                .toList(),
          );
    for (final farmer in pending) {
      await database.markSynced(farmer);
    }
    if (deletes.isNotEmpty) await database.clearPendingDeletes();
    final remoteFarmers = await api.fetchFarmers();
    for (final farmer in remoteFarmers) {
      await database.saveRemoteFarmer(farmer);
    }
    return count;
  }
}
