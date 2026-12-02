
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool isExporting = false;

  Future<void> exportAppData() async {
    setState(() {
      isExporting = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();

      // Collect every saved SharedPreferences key and value.
      final keys = prefs.getKeys().toList()..sort();

      final Map<String, dynamic> savedData = {};

      for (final key in keys) {
        final value = prefs.get(key);

        if (value != null) {
          savedData[key] = value;
        }
      }

      // Prepare backup JSON.
      final backupData = {
        'appName': 'Personal Tracker',
        'backupFormatVersion': 1,
        'exportedAt': DateTime.now().toUtc().toIso8601String(),
        'preferences': savedData,
      };

      final jsonString = const JsonEncoder.withIndent('  ')
          .convert(backupData);

      final timestamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .split('.')
          .first;

      final bytes = Uint8List.fromList(
        utf8.encode(jsonString),
      );

      // Ask the user where to save the JSON file.
       final result = await FilePicker.saveFile(
        dialogTitle: 'Save Personal Tracker Backup',
        fileName: 'personal_tracker_backup_$timestamp.json',
        bytes: bytes,
        );

      if (!mounted) return;

      if (result != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Backup file saved successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Backup export cancelled.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Backup failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isExporting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Data Management',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 16),

          Card(
            child: ListTile(
              leading: const Icon(
                Icons.backup,
                color: Colors.green,
                size: 32,
              ),
              title: const Text(
                'Export App Data',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text(
                'Create a JSON backup of your saved app data.',
              ),
              trailing: isExporting
                  ? const CircularProgressIndicator()
                  : const Icon(Icons.chevron_right),
              onTap: isExporting ? null : exportAppData,
            ),
          ),

          const SizedBox(height: 12),

          Card(
            child: const ListTile(
              leading: Icon(
                Icons.restore,
                color: Colors.blue,
                size: 32,
              ),
              title: Text(
                'Restore App Data',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                'Restore from a previous backup. Coming soon.',
              ),
            ),
          ),

          const SizedBox(height: 20),

          const Text(
            'Your existing app data will not be changed by exporting a backup.',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
