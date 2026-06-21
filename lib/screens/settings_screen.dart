import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../main.dart';
import '../services/audio_service.dart';
import '../widgets/top_bar.dart';
import 'info_web_screen.dart';

/// Audio / haptics preferences plus quick links to the legal pages.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.skyBottom,
      body: AnimatedBuilder(
        animation: progress,
        builder: (context, _) {
          return Column(
            children: [
              TopBar(
                coins: progress.coins,
                level: progress.level,
                leadingIcon: Icons.arrow_back_rounded,
                onLeading: () {
                  AudioService.sfx(Sfx.click);
                  Navigator.of(context).pop();
                },
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
                  children: [
                    Text('SETTINGS', style: AppText.display(size: 28)),
                    const SizedBox(height: 16),
                    _Card(children: [
                      _SwitchRow(
                        icon: Icons.volume_up_rounded,
                        label: 'Sound effects',
                        value: progress.sound,
                        onChanged: progress.setSound,
                      ),
                      _Slider(
                        label: 'SFX volume',
                        value: progress.sfxVol,
                        enabled: progress.sound,
                        onChanged: progress.setSfxVol,
                      ),
                      const Divider(color: Colors.white12, height: 24),
                      _SwitchRow(
                        icon: Icons.music_note_rounded,
                        label: 'Music',
                        value: progress.music,
                        onChanged: progress.setMusic,
                      ),
                      _Slider(
                        label: 'Music volume',
                        value: progress.musicVol,
                        enabled: progress.music,
                        onChanged: progress.setMusicVol,
                      ),
                      const Divider(color: Colors.white12, height: 24),
                      _SwitchRow(
                        icon: Icons.vibration_rounded,
                        label: 'Vibration',
                        value: progress.vibration,
                        onChanged: progress.setVibration,
                      ),
                    ]),
                    const SizedBox(height: 18),
                    _Card(children: [
                      _LinkRow(
                        icon: Icons.privacy_tip_rounded,
                        label: 'Privacy Policy',
                        onTap: () => _open(context, 'Privacy Policy',
                            'https://towersiiege.com/privacy-policy.html'),
                      ),
                      const Divider(color: Colors.white12, height: 20),
                      _LinkRow(
                        icon: Icons.support_agent_rounded,
                        label: 'Support',
                        onTap: () => _open(context, 'Support',
                            'https://towersiiege.com/support.html'),
                      ),
                    ]),
                    const SizedBox(height: 18),
                    Center(
                      child: Text('Tower Siege  •  v1.0.0',
                          style: AppText.body(
                              size: 12, color: AppColors.textDark)),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _open(BuildContext context, String title, String url) {
    AudioService.sfx(Sfx.click);
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => InfoWebScreen(title: title, url: url),
    ));
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(children: children),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.gold, size: 22),
        const SizedBox(width: 12),
        Expanded(
            child: Text(label, style: AppText.heading(size: 16, color: Colors.white))),
        Switch(
          value: value,
          activeThumbColor: AppColors.green,
          onChanged: (v) {
            AudioService.sfx(Sfx.click);
            onChanged(v);
          },
        ),
      ],
    );
  }
}

class _Slider extends StatelessWidget {
  const _Slider({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });
  final String label;
  final double value;
  final bool enabled;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Row(
        children: [
          SizedBox(
            width: 96,
            child: Text(label,
                style: AppText.body(size: 13, color: AppColors.textDim)),
          ),
          Expanded(
            child: Slider(
              value: value,
              activeColor: AppColors.blueLight,
              inactiveColor: Colors.white24,
              onChanged: enabled ? onChanged : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(icon, color: AppColors.blueLight, size: 22),
            const SizedBox(width: 12),
            Expanded(
                child: Text(label,
                    style: AppText.heading(size: 16, color: Colors.white))),
            const Icon(Icons.chevron_right_rounded, color: Colors.white54),
          ],
        ),
      ),
    );
  }
}
