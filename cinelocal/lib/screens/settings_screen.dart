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

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsService>();
    _apiKeyController.text = settings.tmdbApiKey ?? '';
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Watch settings to rebuild when folders change
    final settings = context.watch<SettingsService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          _buildSectionHeader('Library Folders'),
          ...settings.folders.map(
            (path) => ListTile(
              title: Text(path),
              leading: const Icon(Icons.folder),
              trailing: IconButton(
                icon: const Icon(Icons.delete),
                onPressed: () => settings.removeFolder(path),
              ),
            ),
          ),
          ListTile(
            title: const Text('Add Folder'),
            leading: const Icon(Icons.add),
            onTap: () async {
              String? selectedDirectory = await FilePicker.platform
                  .getDirectoryPath();
              if (selectedDirectory != null) {
                await settings.addFolder(selectedDirectory);
                // Optional: Auto-scan when folder added?
                // Prompt: "Manual rescan only (no background scanning)" -> But adding a folder implies we want to see it?
                // Left it to manual "Rescan Library" button for strict compliance with "Manual rescan only".
              }
            },
          ),

          const Divider(),
          _buildSectionHeader('Actions'),
          ListTile(
            title: const Text('Rescan Library'),
            subtitle: const Text('Update checking for new files'),
            leading: const Icon(Icons.refresh),
            onTap: () {
              context.read<LibraryService>().refreshLibrary();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Scanning started...')),
              );
            },
          ),

          const Divider(),
          _buildSectionHeader('Playback'),
          SwitchListTile(
            title: const Text('Remember Last Player'),
            subtitle: const Text('Always use the last selected video player'),
            value: settings.settings.rememberLastPlayer,
            onChanged: (val) => settings.setRememberLastPlayer(val),
          ),

          const Divider(),
          _buildSectionHeader('Storage'),
          ListTile(
            title: const Text('Clear Cache'),
            subtitle: const Text('Remove downloaded images and metadata'),
            leading: const Icon(Icons.delete_outline),
            onTap: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Clear Cache?'),
                  content: const Text(
                    'This will remove all downloaded images and metadata. They will be re-downloaded as needed.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Clear'),
                    ),
                  ],
                ),
              );

              if (confirm == true && context.mounted) {
                await context.read<CacheService>().clearCache();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Cache cleared')),
                  );
                }
              }
            },
          ),

          const Divider(),
          _buildSectionHeader('TMDB Configuration'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: TextField(
              controller: _apiKeyController,
              decoration: const InputDecoration(
                labelText: 'TMDB API Key',
                hintText: 'Enter your API Key',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                settings.setTmdbApiKey(value.trim());
              },
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'A valid TMDB API Key is required for fetching metadata. '
              'You can get one from themoviedb.org.',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ),

          const Divider(),
          _buildSectionHeader('About'),
          const ListTile(title: Text('Cine Local'), subtitle: Text('v1.0.0')),
          const ListTile(
            title: Text('Data Source'),
            subtitle: Text(
              'This product uses the TMDB API but is not endorsed or certified by TMDB.',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
