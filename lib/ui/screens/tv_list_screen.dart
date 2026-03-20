import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/tv_device.dart';
import '../../providers/tv_remote_provider.dart';
import '../widgets/connection_status_indicator.dart';
import 'remote_control_screen.dart';

/// Screen that discovers and lists Samsung TVs; user selects one to connect.
class TvListScreen extends StatefulWidget {
  const TvListScreen({super.key});

  @override
  State<TvListScreen> createState() => _TvListScreenState();
}

class _TvListScreenState extends State<TvListScreen> {
  final _ipController = TextEditingController();
  final _nameController = TextEditingController(text: 'Samsung TV');

  @override
  void initState() {
    super.initState();
    // Start automatic multicast DNS discovery when the screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<TvRemoteProvider>().startDiscovery();
    });
  }

  @override
  void dispose() {
    _ipController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Samsung TV Remote'),
        actions: [
          Consumer<TvRemoteProvider>(
            builder: (_, provider, __) => ConnectionStatusIndicator(
              state: provider.connectionState,
              compact: true,
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Consumer<TvRemoteProvider>(
        builder: (context, provider, _) {
          return RefreshIndicator(
            onRefresh: () => provider.startDiscovery(),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Select a TV on your WiFi',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Samsung TVs are discovered automatically via multicast DNS.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                              ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: provider.isScanning
                              ? null
                              : () => provider.startDiscovery(),
                          icon: provider.isScanning
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.wifi_find),
                          label: Text(
                            provider.isScanning
                                ? 'Scanning network (mDNS)...'
                                : 'Scan again for TVs',
                          ),
                        ),
                        const SizedBox(height: 16),
                        _ManualAddSection(
                          ipController: _ipController,
                          nameController: _nameController,
                          onAdd: () {
                            provider.addManualTv(
                              _ipController.text,
                              name: _nameController.text,
                            );
                            _ipController.clear();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                if (provider.scanError != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Card(
                        color: Theme.of(context).colorScheme.errorContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(provider.scanError!),
                        ),
                      ),
                    ),
                  ),
                if (provider.discoveredTvs.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: Text(
                        'Detected Samsung TVs',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ),
                if (provider.discoveredTvs.isNotEmpty)
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final tv = provider.discoveredTvs[index];
                        return _TvListTile(
                          device: tv,
                          onTap: () => _connectAndOpenRemote(context, provider, tv),
                        );
                      },
                      childCount: provider.discoveredTvs.length,
                    ),
                  ),
                if (provider.discoveredTvs.isEmpty && !provider.isScanning)
                  const SliverFillRemaining(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'No Samsung TVs found.\nEnsure the TV is on and on the same WiFi, or add by IP below.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  )
                else if (provider.discoveredTvs.isEmpty && provider.isScanning)
                  const SliverFillRemaining(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text('Searching for Samsung TVs on your network...'),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _connectAndOpenRemote(
    BuildContext context,
    TvRemoteProvider provider,
    TvDevice device,
  ) async {
    await provider.connectToTv(device);
    if (!context.mounted) return;
    // Navigate to remote screen after initiating connection.
    // The remote UI itself reflects the live connection status.
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const RemoteControlScreen(),
      ),
    );
  }
}

class _ManualAddSection extends StatelessWidget {
  const _ManualAddSection({
    required this.ipController,
    required this.nameController,
    required this.onAdd,
  });

  final TextEditingController ipController;
  final TextEditingController nameController;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Add TV by IP',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: ipController,
              decoration: const InputDecoration(
                labelText: 'IP address',
                hintText: '192.168.1.100',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Name',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.tonal(
              onPressed: onAdd,
              child: const Text('Add TV'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TvListTile extends StatelessWidget {
  const _TvListTile({
    required this.device,
    required this.onTap,
  });

  final TvDevice device;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: const Icon(Icons.tv),
        ),
        title: Text(device.name),
        subtitle: Text(device.ipAddress),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
