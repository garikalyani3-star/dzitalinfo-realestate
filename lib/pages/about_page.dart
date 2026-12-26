import "dart:convert";
import "package:flutter/material.dart";
import "package:flutter_quill/flutter_quill.dart";
import "package:http/http.dart" as http;
import "package:shared_preferences/shared_preferences.dart";
import "../layout/app_shell.dart";

const String _aboutUrl = "https://kirbilifesciences.com/urban-estates-api/app_about.php";

class AboutAppPage extends StatefulWidget {
  const AboutAppPage({super.key});

  @override
  State<AboutAppPage> createState() => _AboutAppPageState();
}

class _AboutAppPageState extends State<AboutAppPage> {
  final _controller = QuillController.basic();
  final _password = TextEditingController();
  bool _loading = true;
  bool _loaded = false;
  bool _admin = false;
  bool _editing = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _controller.readOnly = true;
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final res = await http.get(Uri.parse(_aboutUrl));
      final body = jsonDecode(res.body);
      if (body["success"] != true) throw "Load failed";
      if (!mounted) return;
      if (body["data"] != null) {
        _controller.document = Document.fromJson(jsonDecode(body["data"]));
      }
      _admin = (prefs.getString("user_role") ?? "").trim().toLowerCase() == "admin";
      _loaded = true;
    } catch (e) {
      if (mounted) _message("Error: $e");
    }
    if (mounted) setState(() => _loading = false);
  }

  void _message(String text) {
    showDialog(context: context, builder: (_) => AlertDialog(content: Text(text)));
  }

  void _setEditing(bool value) {
    setState(() {
      _editing = value;
      _controller.readOnly = !value;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final res = await http.post(
        Uri.parse(_aboutUrl),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "password": _password.text.trim(),
          "content": jsonEncode(_controller.document.toDelta().toJson()),
        }),
      );
      final body = jsonDecode(res.body);
      if (!mounted) return;
      if (body["success"] == true) {
        _password.clear();
        _setEditing(false);
        _message("Saved");
      } else {
        _message("${body["message"] ?? "Save failed"}");
      }
    } catch (e) {
      if (mounted) _message("Error: $e");
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: "About",
      body: Localizations.override(
        context: context,
        delegates: const [FlutterQuillLocalizations.delegate],
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  if (_editing)
                    QuillSimpleToolbar(
                      controller: _controller,
                      config: const QuillSimpleToolbarConfig(
                        multiRowsDisplay: false,
                        showFontFamily: false,
                        showColorButton: false,
                        showBackgroundColorButton: false,
                        showLink: false,
                        showSearchButton: false,
                        showAlignmentButtons: true,
                      ),
                    ),
                  Expanded(
                    child: Container(
                      color: Colors.white,
                      child: QuillEditor.basic(
                        controller: _controller,
                        config: const QuillEditorConfig(padding: EdgeInsets.all(16)),
                      ),
                    ),
                  ),
                  if (_editing)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _password,
                              obscureText: true,
                              decoration: const InputDecoration(labelText: "Admin Password", isDense: true),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: _saving ? null : _save,
                            child: Text(_saving ? "Saving..." : "Save"),
                          ),
                        ],
                      ),
                    )
                  else if (_admin && _loaded)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: ElevatedButton.icon(
                        onPressed: () => _setEditing(true),
                        icon: const Icon(Icons.edit),
                        label: const Text("Edit"),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
