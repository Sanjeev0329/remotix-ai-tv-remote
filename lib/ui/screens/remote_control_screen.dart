import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/remote_command.dart';
import '../../providers/tv_remote_provider.dart';
import '../../providers/voice_provider.dart';
import '../widgets/circular_dpad.dart';
import '../widgets/connection_status_indicator.dart';
import '../widgets/remote_button.dart';
import '../widgets/remote_button_group.dart';

/// Main remote control UI styled like a physical TV remote with circular D-pad and grouped sections.
class RemoteControlScreen extends StatelessWidget {
  const RemoteControlScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Remote'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          Consumer<TvRemoteProvider>(
            builder: (_, provider, __) => ConnectionStatusIndicator(
              state: provider.connectionState,
              compact: true,
            ),
          ),
          const SizedBox(width: 8),
          Consumer<TvRemoteProvider>(
            builder: (_, provider, __) => IconButton(
              icon: const Icon(Icons.link_off),
              tooltip: 'Disconnect',
              onPressed: provider.isConnected
                  ? () async {
                      await provider.disconnect();
                      if (context.mounted) Navigator.of(context).pop();
                    }
                  : null,
            ),
          ),
        ],
      ),
      body: Consumer<TvRemoteProvider>(
        builder: (context, tvProvider, _) {
          if (!tvProvider.isConnected && !tvProvider.connectionState.isConnecting) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.tv_off, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    'Not connected',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Select TV'),
                  ),
                ],
              ),
            );
          }

          final isDark = Theme.of(context).brightness == Brightness.dark;
          final remoteBg = isDark ? const Color(0xFF1C1C22) : const Color(0xFFD8D8DE);

          return ChangeNotifierProvider<VoiceProvider>(
            create: (_) => VoiceProvider(remoteService: tvProvider.remoteService),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                children: [
                  if (tvProvider.isAutoReconnecting)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Auto-reconnecting to last TV...',
                            style: TextStyle(fontSize: 13, color: Colors.blue),
                          ),
                        ],
                      ),
                    ),
                  ConnectionStatusIndicator(state: tvProvider.connectionState),
                  if (tvProvider.currentDevice != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        tvProvider.currentDevice!.name,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.6),
                            ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  Consumer<VoiceProvider>(
                    builder: (context, voice, _) =>
                        _VoiceStatusCard(voice: voice),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: remoteBg,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF2A2A32)
                            : const Color(0xFFC0C0C8),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                              alpha: isDark ? 0.4 : 0.15),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RemoteButtonGroup(
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 18,
                            runSpacing: 12,
                            children: [
                              RemoteButton(
                                icon: Icons.power_settings_new,
                                label: 'Power',
                                size: 56,
                                accent: true,
                                onPressed: () =>
                                    tvProvider.sendCommand(RemoteCommand.power),
                              ),
                              Consumer<VoiceProvider>(
                                builder: (context, voice, _) => RemoteButton(
                                  icon: voice.isListening
                                      ? Icons.mic
                                      : Icons.mic_none,
                                  label: voice.isListening ? 'Listening' : 'Mic',
                                  size: 56,
                                  primary: true,
                                  onPressed: () => voice.toggleListening(),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        RemoteButtonGroup(
                          title: 'VOLUME',
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              RemoteButton(
                                icon: Icons.remove,
                                label: 'Vol -',
                                size: 52,
                                onPressed: () => tvProvider
                                    .sendCommand(RemoteCommand.volumeDown),
                              ),
                              RemoteButton(
                                icon: Icons.volume_off,
                                label: 'Mute',
                                size: 48,
                                onPressed: () => tvProvider
                                    .sendCommand(RemoteCommand.mute),
                              ),
                              RemoteButton(
                                icon: Icons.add,
                                label: 'Vol +',
                                size: 52,
                                onPressed: () => tvProvider
                                    .sendCommand(RemoteCommand.volumeUp),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        RemoteButtonGroup(
                          title: 'CHANNEL',
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 24,
                            runSpacing: 12,
                            children: [
                              RemoteButton(
                                icon: Icons.keyboard_arrow_down,
                                label: 'Ch -',
                                size: 52,
                                onPressed: () => tvProvider
                                    .sendCommand(RemoteCommand.channelDown),
                              ),
                              RemoteButton(
                                icon: Icons.keyboard_arrow_up,
                                label: 'Ch +',
                                size: 52,
                                onPressed: () => tvProvider
                                    .sendCommand(RemoteCommand.channelUp),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        RemoteButtonGroup(
                          title: 'NAVIGATION',
                          padding: const EdgeInsets.symmetric(
                              vertical: 16, horizontal: 12),
                          child: CircularDpad(
                            onUp: () =>
                                tvProvider.sendCommand(RemoteCommand.up),
                            onDown: () =>
                                tvProvider.sendCommand(RemoteCommand.down),
                            onLeft: () =>
                                tvProvider.sendCommand(RemoteCommand.left),
                            onRight: () =>
                                tvProvider.sendCommand(RemoteCommand.right),
                            onEnter: () =>
                                tvProvider.sendCommand(RemoteCommand.enter),
                          ),
                        ),
                        const SizedBox(height: 14),
                        RemoteButtonGroup(
                          title: 'MENU',
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 20,
                            runSpacing: 12,
                            children: [
                              RemoteButton(
                                icon: Icons.home_rounded,
                                label: 'Home',
                                size: 52,
                                onPressed: () =>
                                    tvProvider.sendCommand(RemoteCommand.home),
                              ),
                              RemoteButton(
                                icon: Icons.arrow_back_rounded,
                                label: 'Back',
                                size: 52,
                                onPressed: () =>
                                    tvProvider.sendCommand(RemoteCommand.back),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Tip: Say "open youtube" or "search avengers trailer"',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.55),
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _VoiceStatusCard extends StatelessWidget {
  const _VoiceStatusCard({required this.voice});

  final VoiceProvider voice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF202028) : const Color(0xFFF0F0F4);
    final border = isDark ? const Color(0xFF2C2C34) : const Color(0xFFD0D0D8);

    final text = voice.recognizedText.trim().isEmpty
        ? (voice.isListening ? 'Listening…' : 'Press Mic and speak a command')
        : voice.recognizedText;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                voice.isListening ? Icons.hearing : Icons.mic_none,
                size: 16,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                voice.isListening ? 'Voice active' : 'Voice',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            text,
            style: theme.textTheme.bodyMedium,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (voice.lastError != null) ...[
            const SizedBox(height: 6),
            Text(
              voice.lastError!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
