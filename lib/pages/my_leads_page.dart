import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:url_launcher/url_launcher.dart";
import "../config/app_config.dart";
import "../layout/app_shell.dart";
import "../services/api_service.dart";

const Color _navy = Color(0xFF062B55);
const Color _teal = Color(0xFF12A8B0);
const Color _green = Color(0xFF16A34A);

String _toPhone(String raw) {
  var digits = raw.replaceAll(RegExp(r"[^0-9]"), "").replaceFirst(RegExp(r"^0+"), "");
  if (digits.length == 10) digits = "91$digits";
  return digits.length >= 11 ? digits : "";
}

Future<void> _openCall(String phone) async {
  final p = _toPhone(phone);
  if (p.isEmpty) return;
  await launchUrl(Uri.parse("tel:+$p"), mode: LaunchMode.externalApplication);
}

Future<void> _openWhatsApp(String phone) async {
  final p = _toPhone(phone);
  if (p.isEmpty) return;
  await launchUrl(Uri.parse("https://wa.me/$p"), mode: LaunchMode.externalApplication);
}

Widget _roundButton(IconData icon, VoidCallback onTap) {
  return InkWell(
    onTap: onTap,
    customBorder: const CircleBorder(),
    child: CircleAvatar(radius: 18, backgroundColor: _green, child: Icon(icon, size: 18, color: Colors.white)),
  );
}

class MyLeadsPage extends StatefulWidget {
  const MyLeadsPage({super.key});

  @override
  State<MyLeadsPage> createState() => _MyLeadsPageState();
}

class _MyLeadsPageState extends State<MyLeadsPage> {
  bool _loading = true;
  String? _error;
  String _search = "";
  Set<String> _me = {};
  bool _isAdmin = false;

  List<Map<String, dynamic>> _properties = [];
  List<Map<String, dynamic>> _visits = [];

  @override
  void initState() {
    super.initState();
    _initAndLoad();
  }

  Future<void> _initAndLoad() async {
    final prefs = await SharedPreferences.getInstance();
    _me = [prefs.getString("user_name"), prefs.getString("user_mobile")]
        .map((x) => (x ?? "").trim().toLowerCase())
        .where((x) => x.isNotEmpty)
        .toSet();
    _isAdmin = (prefs.getString("user_role") ?? "").trim().toLowerCase() == "admin";
    await _fetchData();
  }

  List<Map<String, dynamic>> _extractList(dynamic res) {
    dynamic list = res;
    if (res is Map) list = res["data"] ?? res["visits"] ?? res["properties"];
    if (list is! List) return [];
    return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  String _safeText(dynamic value, [String fallback = ""]) {
    final s = (value ?? "").toString().trim();
    return s.isEmpty ? fallback : s;
  }

  bool _mine(dynamic value) => _me.contains(_safeText(value).toLowerCase());

  Future<void> _fetchData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiService.get("${AppConfig.searchPropertiesUrl}?all=1"),
        ApiService.get(AppConfig.visitsUrl).catchError((_) => []),
      ]);
      if (!mounted) return;
      setState(() {
        _properties = _extractList(results[0]);
        _visits = _extractList(results[1]);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> _buildRows() {
    final propMap = <String, Map<String, dynamic>>{};
    for (final p in _properties) {
      propMap[_safeText(p["id"])] = p;
    }

    final rows = <Map<String, dynamic>>[];
    final visitedIds = <String>{};

    for (final v in _visits) {
      final pid = _safeText(v["property_id"]);
      visitedIds.add(pid);
      final p = propMap[pid];
      if (p == null) continue;
      if (!_isAdmin && !_mine(p["uploaded_by"]) && !_mine(v["user_name"]) && !_mine(v["mobile_number"]) && !_mine(v["uploaded_by"])) continue;

      final details = _safeText(v["details"]);
      final remarks = details.toLowerCase().contains("by visit mobile")
          ? "by visit mobile"
          : (details.isNotEmpty ? "$details - by schedule visit" : "by schedule visit");
      final dt = [_safeText(v["visit_date"]), _safeText(v["visit_time"])].where((s) => s.isNotEmpty).join(" ");

      rows.add({
        "property": p,
        "user_name": _safeText(v["user_name"], "-"),
        "mobile": _safeText(v["mobile_number"], "Not available"),
        "visit_dt": dt.isEmpty ? "Not scheduled" : dt,
        "remarks": remarks,
      });
    }

    for (final p in _properties) {
      if (visitedIds.contains(_safeText(p["id"]))) continue;
      if (!_safeText(p["remarks"]).toLowerCase().contains("by visit mobile")) continue;
      if (!_isAdmin && !_mine(p["uploaded_by"])) continue;
      rows.add({
        "property": p,
        "user_name": _safeText(p["uploaded_by"], "-"),
        "mobile": _safeText(p["uploaded_by_mobile"] ?? p["owner_mobile"] ?? p["mobile"], "Not available"),
        "visit_dt": "Not scheduled",
        "remarks": _safeText(p["remarks"]),
      });
    }

    final q = _search.trim().toLowerCase();
    if (q.isEmpty) return rows;
    return rows.where((r) {
      final p = r["property"] as Map<String, dynamic>;
      final text = "${r["user_name"]} ${r["mobile"]} ${r["visit_dt"]} ${r["remarks"]} ${p["title"]} ${p["location"]}";
      return text.toLowerCase().contains(q);
    }).toList();
  }

  Widget _leadCard(Map<String, dynamic> r) {
    final p = r["property"] as Map<String, dynamic>;
    final name = r["user_name"].toString();
    final mobile = r["mobile"].toString();
    final hasPhone = _toPhone(mobile).isNotEmpty;

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LeadDetailsPage(lead: r))),
        leading: CircleAvatar(
          backgroundColor: _navy,
          foregroundColor: Colors.white,
          child: Text(name.isEmpty ? "?" : name[0].toUpperCase()),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800, color: _navy)),
        subtitle: Text("${_safeText(p["location"], "-")}\n${r["remarks"]}", maxLines: 2, overflow: TextOverflow.ellipsis),
        isThreeLine: true,
        trailing: hasPhone
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _roundButton(Icons.call, () => _openCall(mobile)),
                  const SizedBox(width: 8),
                  _roundButton(Icons.chat, () => _openWhatsApp(mobile)),
                ],
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = _buildRows();

    return AppShell(
      title: "My Leads (${rows.length})",
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: InputDecoration(
                hintText: "Search name, mobile, property...",
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text("Error: $_error", textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
                            const SizedBox(height: 10),
                            ElevatedButton(onPressed: _fetchData, child: const Text("Retry")),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _fetchData,
                        child: rows.isEmpty
                            ? ListView(children: const [SizedBox(height: 80), Center(child: Text("No scheduled visits yet."))])
                            : ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                itemCount: rows.length,
                                itemBuilder: (_, i) => _leadCard(rows[i]),
                              ),
                      ),
          ),
        ],
      ),
    );
  }
}

class LeadDetailsPage extends StatelessWidget {
  final Map<String, dynamic> lead;
  const LeadDetailsPage({super.key, required this.lead});

  Widget _line(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 110, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800, color: _navy))),
          Expanded(child: Text(value.isEmpty ? "-" : value)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = lead["property"] as Map<String, dynamic>;
    final name = lead["user_name"].toString();
    final mobile = lead["mobile"].toString();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text("Lead Details"), backgroundColor: _navy, foregroundColor: Colors.white),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: _teal,
                foregroundColor: Colors.white,
                child: Text(name.isEmpty ? "?" : name[0].toUpperCase(), style: const TextStyle(fontSize: 26)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: _navy)),
                    Text(mobile),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 28),
          _line("Property", "${p["title"] ?? ""}"),
          _line("Location", "${p["location"] ?? ""}"),
          _line("Category", "${p["category"] ?? ""}"),
          _line("Visit date", "${lead["visit_dt"]}"),
          _line("Remarks", "${lead["remarks"]}"),
          const SizedBox(height: 16),
          if (_toPhone(mobile).isNotEmpty)
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: _navy),
                    onPressed: () => _openCall(mobile),
                    icon: const Icon(Icons.call),
                    label: const Text("Call"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: _green),
                    onPressed: () => _openWhatsApp(mobile),
                    icon: const Icon(Icons.chat),
                    label: const Text("WhatsApp"),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
