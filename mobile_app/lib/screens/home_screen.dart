import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

class RecapHomeScreen extends StatefulWidget {
  const RecapHomeScreen({super.key});

  @override
  State<RecapHomeScreen> createState() => _RecapHomeScreenState();
}

class _RecapHomeScreenState extends State<RecapHomeScreen> {
  final TextEditingController _apiUrlController =
      TextEditingController(text: "https://your-backend-url.com");
  final TextEditingController _scriptController = TextEditingController();
  final TextEditingController _durationController =
      TextEditingController(text: "10");

  String _selectedVoice = "my-MM-NilarNeural";
  String? _videoPath;
  String? _videoName;
  String _generatedNarration = "";
  String? _downloadPath;
  bool _isLoading = false;

  Future<void> _pickVideo() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.video);
    if (result != null && result.files.single.path != null) {
      setState(() {
        _videoPath = result.files.single.path!;
        _videoName = result.files.single.name;
      });
    }
  }

  Future<void> _generateRecap() async {
    if (_videoPath == null || _scriptController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Video နဲ့ Scene စာသားကို ထည့်ပေးပါ။")),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _generatedNarration = "";
      _downloadPath = null;
    });

    try {
      final uri = Uri.parse("${_apiUrlController.text.trim()}/process-recap");
      final request = http.MultipartRequest("POST", uri)
        ..fields["source_text"] = _scriptController.text.trim()
        ..fields["duration_sec"] = _durationController.text.trim()
        ..fields["voice"] = _selectedVoice
        ..fields["mute_original"] = "true"
        ..files.add(await http.MultipartFile.fromPath("video", _videoPath!));

      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _generatedNarration = data["narration"] ?? "";
          _downloadPath =
              "${_apiUrlController.text.trim()}${data["download_url"]}";
        });
      } else {
        setState(() {
          _generatedNarration = "Error: ${response.statusCode} - ${response.body}";
        });
      }
    } catch (e) {
      setState(() {
        _generatedNarration = "Connection error: $e";
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Movie Recap Studio")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _apiUrlController,
              decoration: const InputDecoration(
                labelText: "Backend Server URL",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickVideo,
              icon: const Icon(Icons.video_file),
              label: Text(_videoName ?? "Video ဖိုင် ရွေးရန်"),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _selectedVoice,
              decoration: const InputDecoration(
                labelText: "Edge-TTS မြန်မာအသံ",
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: "my-MM-NilarNeural",
                  child: Text("Nilar (Female - my-MM-NilarNeural)"),
                ),
                DropdownMenuItem(
                  value: "my-MM-ThihaNeural",
                  child: Text("Thiha (Male - my-MM-ThihaNeural)"),
                ),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _selectedVoice = val);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _durationController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Scene Duration (Seconds)",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _scriptController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: "Transcript / Scene Dialogue",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _isLoading ? null : _generateRecap,
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text("Generate Recap & Dub"),
            ),
            const SizedBox(height: 20),
            if (_generatedNarration.isNotEmpty) ...[
              const Text(
                "Generated Myanmar Narration:",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              SelectableText(_generatedNarration),
            ],
            if (_downloadPath != null) ...[
              const SizedBox(height: 12),
              SelectableText("Video Link: $_downloadPath"),
            ],
          ],
        ),
      ),
    );
  }
}
