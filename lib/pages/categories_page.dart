import "dart:convert";
import "package:flutter/material.dart";
import "package:http/http.dart" as http;
import "../layout/app_shell.dart";

const String _url = "https://kirbilifesciences.com/urban-estates-api/categories.php";

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  final _name = TextEditingController();
  List _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _message(String text) {
    if (!mounted) return;
    showDialog(context: context, builder: (_) => AlertDialog(content: Text(text)));
  }

  Future<void> _load() async {
    try {
      final res = await http.get(Uri.parse(_url));
      final data = jsonDecode(res.body)["data"] as List;
      if (mounted) setState(() => _items = data);
    } catch (e) {
      _message("Failed: $e");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<bool> _send(Map<String, dynamic> body) async {
    try {
      final res = await http.post(Uri.parse(_url), headers: {"Content-Type": "application/json"}, body: jsonEncode(body));
      final data = jsonDecode(res.body);
      if (data["status"] == true) {
        await _load();
        return true;
      }
      _message("${data["message"] ?? "Failed"}");
    } catch (e) {
      _message("Failed: $e");
    }
    return false;
  }

  Future<void> _add() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    if (await _send({"action": "add", "name": name})) _name.clear();
  }

  Future<void> _edit(Map item) async {
    final ctrl = TextEditingController(text: "${item["name"]}");
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Edit category"),
        content: TextField(controller: ctrl),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text("Save")),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      await _send({"action": "update", "id": item["id"], "name": name});
    }
  }

  Future<void> _delete(Map item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text("Delete ${item["name"]}?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Delete")),
        ],
      ),
    );
    if (ok == true) await _send({"action": "delete", "id": item["id"]});
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: "Categories",
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(child: TextField(controller: _name, decoration: const InputDecoration(hintText: "New category", border: OutlineInputBorder()))),
                    const SizedBox(width: 8),
                    ElevatedButton(onPressed: _add, child: const Text("Add")),
                  ],
                ),
                const SizedBox(height: 12),
                for (final x in _items)
                  Card(
                    child: ListTile(
                      title: Text("${x["name"]}"),
                      trailing: "${x["name"]}".toLowerCase() == "others"
                          ? null
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(icon: const Icon(Icons.edit, color: Colors.orange), onPressed: () => _edit(x as Map)),
                                IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _delete(x as Map)),
                              ],
                            ),
                    ),
                  ),
              ],
            ),
    );
  }
}
