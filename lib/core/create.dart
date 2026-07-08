import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Clipboard management
import 'package:file_picker/file_picker.dart'; // File saving dialog
import 'package:shared_preferences/shared_preferences.dart'; // Data persistence

class CreatePage extends StatefulWidget {
  const CreatePage({super.key});

  @override
  State<CreatePage> createState() => _CreatePageState();
}

class _CreatePageState extends State<CreatePage> {
  final TextEditingController _linkController = TextEditingController();
  final TextEditingController _pathController =
      TextEditingController(); // Controller for folder path
  final List<Map<String, dynamic>> _linkList = [];
  String? _selectedFolderPath; // Holds the selected directory path

  @override
  void initState() {
    super.initState();
    _loadSavedData(); // Load saved links & folder path when the app opens
  }

  // Load links and folder path from SharedPreferences
  Future<void> _loadSavedData() async {
    final prefs = await SharedPreferences.getInstance();
    final String? savedLinksString = prefs.getString('saved_telelinks');
    final String? savedPath = prefs.getString('export_folder_path');

    if (savedLinksString != null) {
      setState(() {
        _linkList.addAll(
          List<Map<String, dynamic>>.from(jsonDecode(savedLinksString)),
        );
      });
    }

    if (savedPath != null && savedPath.isNotEmpty) {
      setState(() {
        _selectedFolderPath = savedPath;
        _pathController.text = savedPath; // Update text box
      });
    } else {
      // If no folder path is saved, prompt user to select one immediately after startup
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _selectFolderPath();
      });
    }
  }

  // Pick a directory path and save it permanently
  Future<void> _selectFolderPath() async {
    String? path = await FilePicker.getDirectoryPath(
      dialogTitle: 'Select Folder for JSON Exports',
    );

    if (path != null) {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _selectedFolderPath = path;
        _pathController.text = path; // Update text box
      });
      await prefs.setString('export_folder_path', path);
    }
  }

  // Save links to SharedPreferences on any state change
  Future<void> _saveLinksToStorage() async {
    final prefs = await SharedPreferences.getInstance();
    String encodedData = jsonEncode(_linkList);
    await prefs.setString('saved_telelinks', encodedData);
  }

  // Paste link from Clipboard and add to list
  Future<void> _pasteFromClipboard() async {
    ClipboardData? clipboardData = await Clipboard.getData(
      Clipboard.kTextPlain,
    );

    if (clipboardData != null && clipboardData.text != null) {
      String pastedText = clipboardData.text!.trim();

      if (pastedText.isNotEmpty) {
        setState(() {
          _linkList.add({"is_done": false, "url": pastedText});
          _linkController
              .clear(); // Clear input field immediately for next link
        });
        _saveLinksToStorage(); // Auto-save after pasting
      }
    }
  }

  // Show a confirmation dialog to clear all links
  void _clearAllLinks() {
    if (_linkList.isEmpty) return;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Clear All Links?'),
          content: const Text(
            'Are you sure you want to permanently delete all links from the list?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('No'),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  _linkList.clear();
                });
                _saveLinksToStorage(); // Update storage after clearing
                Navigator.of(context).pop();
              },
              child: const Text(
                'Yes, Clear All',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }

  // Export the current list into an auto-incremented data_X.json file
  Future<void> _exportToJsonFile() async {
    if (_linkList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The list is empty. There are no links to export!'),
        ),
      );
      return;
    }

    // Ensure a directory is selected before exporting
    if (_selectedFolderPath == null || _selectedFolderPath!.isEmpty) {
      await _selectFolderPath();
      if (_selectedFolderPath == null || _selectedFolderPath!.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a folder path to export.'),
          ),
        );
        return;
      }
    }

    try {
      // Find the next available index number dynamically
      int fileIndex = 1;
      String fullPath;
      do {
        fullPath =
            '$_selectedFolderPath${Platform.pathSeparator}data_$fileIndex.json';
        fileIndex++;
      } while (File(fullPath).existsSync());

      // Convert data to formatted JSON string
      String jsonString = const JsonEncoder.withIndent('  ').convert(_linkList);

      // Write data directly to the new calculated file path
      final file = File(fullPath);
      await file.writeAsString(jsonString);

      if (mounted) {
        String fileName = fullPath.split(Platform.pathSeparator).last;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved successfully as $fileName!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Export failed: $e')));
      }
    }
  }

  @override
  void dispose() {
    _linkController.dispose();
    _pathController.dispose(); // Dispose path controller
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Input Section
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _linkController,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.link),
                hintText: 'Paste link here...',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  onPressed: _pasteFromClipboard,
                  icon: const Icon(Icons.paste),
                ),
              ),
            ),
          ),

          // Display Links List
          Expanded(
            child: _linkList.isEmpty
                ? const Center(child: Text('No links added yet.'))
                : ListView.builder(
                    itemCount: _linkList.length,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemBuilder: (context, index) {
                      final item = _linkList[index];
                      return ListTile(
                        leading: const Icon(Icons.radio_button_unchecked),
                        title: Text(
                          item['url'] ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () {
                            setState(() {
                              _linkList.removeAt(index);
                            });
                            _saveLinksToStorage(); // Auto-save after deletion
                          },
                        ),
                        onTap: () {},
                      );
                    },
                  ),
          ),

          // Combined Bottom Section (Folder TextField + Action Buttons in One Line)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Left Side: Folder Path inside a Clean, Read-Only/Disabled Style TextField
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: SizedBox(
                      height: 40, // ඔයා දීපු උස
                      child: TextField(
                        controller: _pathController,
                        readOnly: true,
                        textAlignVertical: TextAlignVertical
                            .center, // 👈 Text එක සිරස්ව කෙලින්ම මැදට ගන්නවා
                        style: const TextStyle(
                          fontSize: 13,
                        ), // 👈 40 height එකට මැච් වෙන්න text size එක පොඩ්ඩක් අඩු කළා
                        decoration: InputDecoration(
                          isDense:
                              true, // 👈 Default උස compact කරන්න මේක අනිවාර්යයි
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                          ), // 👈 ඇතුළේ text එකට හරියන padding එක
                          labelText: 'Export Folder',
                          hintText: 'No folder selected',
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(
                            Icons.folder_outlined,
                            size: 18,
                          ), // 👈 පොඩ්ඩක් size එක බැලන්ස් කළා
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.folder_open, size: 18),
                            padding: EdgeInsets
                                .zero, // 👈 Icon එක වටේ තියෙන අනවශ්‍ය ඉඩ අයින් කරයි
                            constraints:
                                const BoxConstraints(), // 👈 IconButton එක කොටුව ඇතුළේ කැපෙන්නේ නැති වෙන්න හදයි
                            tooltip: 'Change Folder Path',
                            onPressed: _selectFolderPath,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Right Side: Your Default Pill-Styled Action Buttons
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // All Clear Button
                    ElevatedButton.icon(
                      onPressed: _clearAllLinks,
                      style: ElevatedButton.styleFrom(
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(50),
                            bottomLeft: Radius.circular(50),
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.delete_forever),
                      label: const Text('All Clear'),
                    ),

                    // Export JSON Button
                    ElevatedButton.icon(
                      onPressed: _exportToJsonFile,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).primaryColor,
                        shadowColor: Theme.of(context).primaryColor,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.only(
                            topRight: Radius.circular(50),
                            bottomRight: Radius.circular(50),
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.download),
                      label: const Text('Export JSON File'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
