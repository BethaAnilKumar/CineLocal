import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../services/settings_service.dart';
import '../services/library_service.dart';
import '../services/cache_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _apiKeyController = TextEditingController();
  final FocusNode _apiKeyFocus = FocusNode();
  bool _isEditingApiKey = false;

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsService>();
    _apiKeyController.text = settings.tmdbApiKey ?? '';
    _isEditingApiKey =
        settings.tmdbApiKey == null || settings.tmdbApiKey!.isEmpty;
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _apiKeyFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final colorScheme = Theme.of(context).colorScheme;

    // Sync controller if settings loaded late
    if (_apiKeyController.text.isEmpty &&
        settings.tmdbApiKey != null &&
        settings.tmdbApiKey!.isNotEmpty &&
        !_isEditingApiKey) {
      _apiKeyController.text = settings.tmdbApiKey!;
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            backgroundColor: Colors.black,
            surfaceTintColor: Colors.transparent,
            expandedHeight: 120,

            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
              title: Text(
                'Settings',
                style: TextStyle(
                  color: colorScheme.onBackground,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                ),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      colorScheme.primary.withOpacity(0.15),
                      Colors.black,
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _buildSectionHeader('Library'),
                _buildLibrarySection(context, settings),
                const SizedBox(height: 24),
                _buildSectionHeader('Integration'),
                _buildTmdbSection(context, settings),
                const SizedBox(height: 24),
                _buildSectionHeader('Playback'),
                _buildPlaybackSection(settings),
                const SizedBox(height: 24),
                _buildSectionHeader('Maintenance'),
                _buildActionsSection(context),
                const SizedBox(height: 24),
                _buildAboutSection(context),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 12),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: Colors.grey,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildLibrarySection(BuildContext context, SettingsService settings) {
    return _SettingsCard(
      children: [
        ...settings.folders.asMap().entries.map((entry) {
          final index = entry.key;
          final path = entry.value;
          final isLast = index == settings.folders.length - 1;
          return Column(
            children: [
              _SettingsTile(
                icon: Icons.folder_rounded,
                iconColor: Colors.amber,
                title: path,
                trailing: IconButton(
                  icon: const Icon(
                    Icons.remove_circle_outline,
                    color: Colors.redAccent,
                  ),
                  onPressed: () => settings.removeFolder(path),
                ),
              ),
              if (!isLast) const _SettingsDivider(),
            ],
          );
        }),
        if (settings.folders.isNotEmpty) const _SettingsDivider(),
        _SettingsTile(
          icon: Icons.create_new_folder_rounded,
          iconColor: Theme.of(context).colorScheme.primary,
          title: 'Add Library Folder',
          subtitle: 'Select a directory to scan for movies and shows',
          onTap: () async {
            String? selectedDirectory = await FilePicker.platform
                .getDirectoryPath();
            if (selectedDirectory != null) {
              await settings.addFolder(selectedDirectory);
            }
          },
        ),
      ],
    );
  }

  Widget _buildTmdbSection(BuildContext context, SettingsService settings) {
    return _SettingsCard(
      children: [
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 300),
          crossFadeState: _isEditingApiKey
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          firstChild: _SettingsTile(
            icon: Icons.movie_filter_rounded,
            iconColor: const Color(0xFF01B4E4), // TMDB Blue
            title: 'TMDB API Key',
            subtitle:
                settings.tmdbApiKey != null && settings.tmdbApiKey!.isNotEmpty
                ? '••••••••••••••••'
                : 'Not Configured',
            trailing: Chip(
              label: Text(
                settings.tmdbApiKey != null && settings.tmdbApiKey!.isNotEmpty
                    ? 'Active'
                    : 'Setup',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
              backgroundColor:
                  settings.tmdbApiKey != null && settings.tmdbApiKey!.isNotEmpty
                  ? Colors.green.withOpacity(0.2)
                  : Colors.orange.withOpacity(0.2),
              labelStyle: TextStyle(
                color:
                    settings.tmdbApiKey != null &&
                        settings.tmdbApiKey!.isNotEmpty
                    ? Colors.greenAccent
                    : Colors.orangeAccent,
              ),
              side: BorderSide.none,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            onTap: () {
              setState(() => _isEditingApiKey = true);
              Future.delayed(Duration.zero, () => _apiKeyFocus.requestFocus());
            },
          ),
          secondChild: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _apiKeyController,
                  focusNode: _apiKeyFocus,
                  decoration: InputDecoration(
                    labelText: 'Enter TMDB API Key',
                    hintText: 'ey...',
                    filled: true,
                    fillColor: Colors.black26,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.white12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: _apiKeyController.clear,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {
                        setState(() => _isEditingApiKey = false);
                        _apiKeyController.text = settings.tmdbApiKey ?? '';
                      },
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () {
                        settings.setTmdbApiKey(_apiKeyController.text.trim());
                        setState(() => _isEditingApiKey = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('API Key updated successfully'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      child: const Text('Save Key'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPlaybackSection(SettingsService settings) {
    return _SettingsCard(
      children: [
        SwitchListTile.adaptive(
          title: const Text('Remember Visual Player'),
          subtitle: const Text(
            'Automatically use the last selected video player',
          ),
          secondary: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.purple.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.video_settings_rounded,
              color: Colors.purpleAccent,
            ),
          ),
          value: settings.settings.rememberLastPlayer,
          onChanged: (val) => settings.setRememberLastPlayer(val),
          activeColor: Theme.of(context).colorScheme.primary,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ],
    );
  }

  Widget _buildActionsSection(BuildContext context) {
    return _SettingsCard(
      children: [
        _SettingsTile(
          icon: Icons.sync_rounded,
          iconColor: Colors.blueAccent,
          title: 'Rescan Library',
          subtitle: 'Search for new movies and episodes',
          onTap: () {
            context.read<LibraryService>().refreshLibrary();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Library scan started in background...'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
        ),
        const _SettingsDivider(),
        _SettingsTile(
          icon: Icons.delete_sweep_rounded,
          iconColor: Colors.redAccent,
          title: 'Clear Image Cache',
          subtitle: 'Free up storage space used by posters',
          onTap: () async {
            final confirm = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Clear Cache?'),
                content: const Text(
                  'This will remove all downloaded images. They will be re-downloaded individually as you browse.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: FilledButton.styleFrom(backgroundColor: Colors.red),
                    child: const Text('Clear'),
                  ),
                ],
              ),
            );

            if (confirm == true && context.mounted) {
              await context.read<CacheService>().clearCache();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Storage cache cleared'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            }
          },
        ),
      ],
    );
  }

  Widget _buildAboutSection(BuildContext context) {
    return _SettingsCard(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Theme.of(context).primaryColor.withOpacity(0.1),
                ),
                child: Icon(
                  Icons.movie_rounded,
                  size: 40,
                  color: Theme.of(context).primaryColor,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Cine Local',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              const Text(
                'Version 1.0.0',
                style: TextStyle(color: Colors.white54),
              ),
              const SizedBox(height: 16),
              const Text(
                'Designed for local media enthusiasts.\nData provided by TMDB.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// --- Reusable Components ---

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;

  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withOpacity(0.6),
                          height: 1.2,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 16),
                trailing!,
              ] else if (onTap != null)
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white.withOpacity(0.3),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 60,
      color: Colors.white.withOpacity(0.05),
    );
  }
}
