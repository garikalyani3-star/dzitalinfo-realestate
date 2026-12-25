import "dart:convert";
import "package:flutter/material.dart";
import "package:http/http.dart" as http;
import "../config/app_config.dart";
import "../layout/app_shell.dart";
import "../services/api_service.dart";

class MasterDataPage extends StatefulWidget {
  const MasterDataPage({super.key});

  @override
  State<MasterDataPage> createState() => _MasterDataPageState();
}

class _MasterDataPageState extends State<MasterDataPage> {
  bool _loading = true;
  String? _error;
  String _search = "";
  String _roleFilter = "all";
  List<Map<String, dynamic>> _users = [];

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiService.get(AppConfig.masterDataUrl);
      final list = (res is List ? res : (res["data"] ?? res["users"] ?? [])) as List;
      if (!mounted) return;
      setState(() => _users = list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList());
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _message(String text) {
    if (!mounted) return;
    showDialog(context: context, builder: (_) => AlertDialog(content: Text(text)));
  }

  Future<void> _send(String method, Map<String, dynamic> body, String okText) async {
    try {
      final request = http.Request(method, Uri.parse(AppConfig.masterDataUrl))
        ..headers["Content-Type"] = "application/json"
        ..body = jsonEncode(body);
      final res = await http.Response.fromStream(await request.send());
      final data = jsonDecode(res.body);
      if (data["success"] == true) {
        await _loadUsers();
        _message(okText);
      } else {
        _message("${data["error"] ?? "Failed"}");
      }
    } catch (e) {
      _message("Failed: $e");
    }
  }

  Future<void> _addLogin() async {
    final name = TextEditingController();
    final mobile = TextEditingController();
    final password = TextEditingController();
    String role = "user";

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text("Add login"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: name, decoration: const InputDecoration(labelText: "Name")),
                TextField(controller: mobile, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: "Mobile (10 digits)")),
                TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: "Password")),
                DropdownButton<String>(
                  value: role,
                  isExpanded: true,
                  items: ["user", "staff", "executive", "admin"].map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                  onChanged: (v) => setDialog(() => role = v ?? "user"),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Add login")),
          ],
        ),
      ),
    );

    if (ok != true) return;
    if (name.text.trim().isEmpty || password.text.trim().isEmpty || !RegExp(r"^\d{10}$").hasMatch(mobile.text.trim())) {
      _message("Enter name, 10-digit mobile and password.");
      return;
    }
    await _send("POST", {
      "username": name.text.trim(),
      "mobile": mobile.text.trim(),
      "password": password.text.trim(),
      "role": role,
      "status": "active",
    }, "Login added");
  }

  @override
  Widget build(BuildContext context) {
    final roles = ["all", "pending", "admin", "executive", "staff", "user"];
    final q = _search.trim().toLowerCase();
    final filtered = _users.where((u) {
      final r = (u["role"] ?? "user").toString().trim().toLowerCase();
      final roleOk = _roleFilter == "all" ||
          (_roleFilter == "pending" ? u["approval_status"] == "pending" : r == _roleFilter);
      if (!roleOk) return false;
      return "${u["username"]} ${u["mobile"]}".toLowerCase().contains(q);
    }).toList();

    return AppShell(
      title: "Master Data (Logins)",
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(hintText: "Search by name or mobile", prefixIcon: Icon(Icons.search), border: OutlineInputBorder(), isDense: true),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: [
                for (final r in roles)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(r[0].toUpperCase() + r.substring(1)),
                      selected: _roleFilter == r,
                      onSelected: (_) => setState(() => _roleFilter = r),
                    ),
                  ),
              ],
            ),
          ),
          TextButton.icon(onPressed: _addLogin, icon: const Icon(Icons.person_add), label: const Text("Add login")),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text("Error: $_error"))
                    : RefreshIndicator(
                        onRefresh: _loadUsers,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: filtered.length,
                          itemBuilder: (_, i) {
                            final u = filtered[i];
                            final pending = u["approval_status"] == "pending";
                            return Card(
                              child: ListTile(
                                leading: const CircleAvatar(child: Icon(Icons.person)),
                                title: Text("${u["username"]}"),
                                subtitle: Text("Mobile: ${u["mobile"] ?? "-"}\nRole: ${u["role"]}"),
                                isThreeLine: true,
                                trailing: pending
                                    ? ElevatedButton(
                                        onPressed: () => _send("PUT", {"id": u["id"], "approval_status": "approved"}, "Approved"),
                                        child: const Text("Approve"),
                                      )
                                    : null,
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
