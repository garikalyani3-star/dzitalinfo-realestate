import "dart:convert";
import "package:flutter/material.dart";
import "package:http/http.dart" as http;
import "../config/app_config.dart";
import "../layout/app_shell.dart";
import "../services/api_service.dart";

const Color _navy = Color(0xFF062B55);

const Map<String, Color> _roleColors = {
  "admin": Color(0xFF1D4ED8),
  "executive": Color(0xFF15803D),
  "staff": Color(0xFF7C3AED),
  "user": Color(0xFFB45309),
};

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
                  items: _roleColors.keys.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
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

  Widget _userCard(Map<String, dynamic> u) {
    final name = "${u["username"] ?? ""}";
    final role = "${u["role"] ?? "user"}".trim().toLowerCase();
    final color = _roleColors[role] ?? _navy;
    final pending = u["approval_status"] == "pending";

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _navy,
          foregroundColor: Colors.white,
          child: Text(name.isEmpty ? "?" : name[0].toUpperCase()),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800, color: _navy)),
        subtitle: Text("${u["mobile"] ?? "-"}"),
        trailing: pending
            ? FilledButton(
                style: FilledButton.styleFrom(backgroundColor: _navy),
                onPressed: () => _send("PUT", {"id": u["id"], "approval_status": "approved"}, "Approved"),
                child: const Text("Approve"),
              )
            : Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                child: Text(
                  role.isEmpty ? "User" : "${role[0].toUpperCase()}${role.substring(1)}",
                  style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filters = ["all", "pending", ..._roleColors.keys];
    final q = _search.trim().toLowerCase();
    final filtered = _users.where((u) {
      final r = "${u["role"] ?? "user"}".trim().toLowerCase();
      final roleOk = _roleFilter == "all" || (_roleFilter == "pending" ? u["approval_status"] == "pending" : r == _roleFilter);
      return roleOk && "${u["username"]} ${u["mobile"]}".toLowerCase().contains(q);
    }).toList();

    return AppShell(
      title: "Manage Logins",
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => _search = v),
                    decoration: InputDecoration(
                      hintText: "Search name or mobile",
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: _navy, foregroundColor: Colors.white),
                  tooltip: "Add login",
                  onPressed: _addLogin,
                  icon: const Icon(Icons.person_add),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              scrollDirection: Axis.horizontal,
              children: [
                for (final r in filters)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(r[0].toUpperCase() + r.substring(1)),
                      selected: _roleFilter == r,
                      selectedColor: _navy,
                      showCheckmark: false,
                      labelStyle: TextStyle(color: _roleFilter == r ? Colors.white : _navy),
                      onSelected: (_) => setState(() => _roleFilter = r),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text("Error: $_error"))
                    : RefreshIndicator(
                        onRefresh: _loadUsers,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: filtered.length,
                          itemBuilder: (_, i) => _userCard(filtered[i]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
