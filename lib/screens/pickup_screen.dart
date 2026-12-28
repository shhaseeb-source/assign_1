import 'package:flutter/material.dart';

import '../models/pickup_point.dart';
import '../services/pickup_service.dart';
import '../services/shop_service.dart';
import '../shop_widgets.dart';
import '../widgets.dart';
import '../widgets/pickup_map.dart';

class PickupScreen extends StatefulWidget {
  const PickupScreen({super.key});

  @override
  State<PickupScreen> createState() => _PickupScreenState();
}

class _PickupScreenState extends State<PickupScreen> {
  final _service = PickupService();
  late Future<List<PickupPoint>> _loading;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loading = _service.loadPoints();
  }

  void _reload() => setState(() => _loading = _service.loadPoints());

  void _pick(PickupPoint point) => showMessage(context, point.name);

  void _showMarker(PickupPoint point) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: ListTile(
            leading: const Icon(Icons.location_on_outlined),
            title: Text(point.name),
            subtitle: Text(point.address),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pickup points'),
        actions: [
          IconButton(
            tooltip: 'Refresh pickup points',
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: FutureBuilder<List<PickupPoint>>(
          future: _loading,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ShopStatus(
                message: 'Could not load pickup points.\n${ShopService.message(snapshot.error!)}',
                onRetry: _reload,
                icon: Icons.cloud_off_outlined,
              );
            }
            final points = snapshot.data!;
            final visible = points.where((point) {
              final query = _query.trim().toLowerCase();
              return point.name.toLowerCase().contains(query) ||
                  point.address.toLowerCase().contains(query);
            }).toList();
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Collect your order for free',
                          style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 4),
                        Text('${points.length} pickup points available',
                          style: TextStyle(color: colors.onSurfaceVariant)),
                        const SizedBox(height: 12),
                        PickupMap(points: points, onMarkerTap: _showMarker),
                        const SizedBox(height: 16),
                        TextField(
                          decoration: const InputDecoration(
                            hintText: 'Search by name or address',
                            prefixIcon: Icon(Icons.search_rounded),
                          ),
                          textInputAction: TextInputAction.search,
                          onChanged: (value) => setState(() => _query = value),
                        ),
                      ],
                    ),
                  ),
                ),
                if (visible.isEmpty)
                  SliverToBoxAdapter(
                    child: ShopStatus(
                      message: points.isEmpty
                          ? 'No pickup points available yet.'
                          : 'No pickup points match your search.',
                      icon: Icons.store_mall_directory_outlined,
                      onRetry: points.isEmpty ? _reload : null,
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                  sliver: SliverList.builder(
                    itemCount: visible.length,
                    itemBuilder: (context, index) {
                      final point = visible[index];
                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          leading: CircleAvatar(
                            backgroundColor: colors.secondaryContainer,
                            foregroundColor: colors.onSecondaryContainer,
                            child: const Icon(Icons.storefront_outlined),
                          ),
                          title: Text(point.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(point.address),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => _pick(point),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
