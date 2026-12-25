import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:url_launcher/url_launcher.dart";
import "../config/app_config.dart";
import "../layout/app_shell.dart";
import "../services/api_service.dart";

class MyLeadsPage extends StatefulWidget {
  const MyLeadsPage({super.key});

  @override
  State<MyLeadsPage> createState() => _MyLeadsPageState();
}

class _MyLeadsPageState extends State<MyLeadsPage> {
  bool _loading = true;
  String? _error;
  String _search = "";
  String _username = "";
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
    _username = (prefs.getString("user_name") ?? prefs.getString("user_mobile") ?? "").trim().toLowerCase();
    _isAdmin = (prefs.getString("user_role") ?? "").trim().toLowerCase() == "admin";
    await _fetchData();
  }

  List<dynamic> _extractList(dynamic res) {
    if (res is List) return res;
    if (res is Map) {
      if (res["data"] is List) return res["data"] as List;
      if (res["visits"] is List) return res["visits"] as List;
      if (res["properties"] is List) return res["properties"] as List;
    }
    return [];
  }

  String _safeText(dynamic value, [String fallback = ""]) {
    if (value == null) return fallback;
    final s = value.toString().trim();
    return s.isEmpty ? fallback : s;
  }

  String _toPhone(dynamic raw) {
    var digits = _safeText(raw).replaceAll(RegExp(r"[^0-9]"), "").replaceFirst(RegExp(r"^0+"), "");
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

  String? _buildImageUrl(Map<String, dynamic> p) {
    final raw = _safeText(p["image1"]).replaceAll("\\", "/");
    if (raw.isEmpty) return null;
    return raw.startsWith("http") ? raw : "${AppConfig.baseUrl}/$raw";
  }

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
      final props = _extractList(results[0])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      final vis = _extractList(results[1])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

      if (!mounted) return;
      setState(() {
        _properties = props;
        _visits = vis;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final propMap = <String, Map<String, dynamic>>{};
    for (final p in _properties) {
      final id = _safeText(p["id"]);
      if (id.isNotEmpty) propMap[id] = p;
    }

    final q = _search.trim().toLowerCase();
    final rows = <Map<String, dynamic>>[];

    final visitedIds = <String>{};
    for (final v in _visits) {
      final pid = _safeText(v["property_id"]);
      if (pid.isNotEmpty) visitedIds.add(pid);
      final p = propMap[pid];
      if (p == null) continue;
      final uploader = _safeText(p["uploaded_by"]).toLowerCase();
                 final myMobile = ((await SharedPreferences.getInstance()).getString("user_mobile") ?? "").trim().toLowerCase();
      final mine = [_username, myMobile].where((x) => x.isNotEmpty).toSet();
      if (!_isAdmin && !mine.contains(uploader) && !mine.contains(_safeText(v["mobile_number"]).toLowerCase()) && !mine.contains(_safeText(v["uploaded_by"]).toLowerCase())) continue;
      final details = _safeText(v["details"]);
      final remarks = RegExp(r"by visit mobile", caseSensitive: false).hasMatch(details)
          ? "by visit mobile"
          : (details.isNotEmpty ? "$details - by schedule visit" : "by schedule visit");
      final dt = [_safeText(v["visit_date"]), _safeText(v["visit_time"])]
          .where((s) => s.isNotEmpty)
          .join(" ");
      final row = {
        "property": p,
        "user_name": _safeText(v["user_name"], "-"),
        "mobile": _safeText(v["mobile_number"], "Not available"),
        "visit_dt": dt.isEmpty ? "Not scheduled" : dt,
        "remarks": remarks,
      };
      if (q.isEmpty || row.values.join(" ").toLowerCase().contains(q) || _safeText(p["title"]).toLowerCase().contains(q)) {
        rows.add(row);
      }
    }

    for (final p in _properties) {
      final pid = _safeText(p["id"]);
      if (visitedIds.contains(pid)) continue;
      if (!_safeText(p["remarks"]).toLowerCase().contains("by visit mobile")) continue;
      final uploader = _safeText(p["uploaded_by"]).toLowerCase();
      if (!_isAdmin && (_username.isEmpty || uploader != _username)) continue;
      final row = {
        "property": p,
        "user_name": _safeText(p["uploaded_by"], "-"),
        "mobile": _safeText(p["uploaded_by_mobile"] ?? p["owner_mobile"] ?? p["mobile"], "Not available"),
        "visit_dt": "Not scheduled",
        "remarks": _safeText(p["remarks"]),
      };
      if (q.isEmpty || row.values.join(" ").toLowerCase().contains(q) || _safeText(p["title"]).toLowerCase().contains(q)) {
        rows.add(row);
      }
    }

    return AppShell(
      title: "My Leads (${rows.length})",
      body: RefreshIndicator(
        onRefresh: _fetchData,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                onChanged: (v) => setState(() => _search = v),
                decoration: const InputDecoration(
                  hintText: "Search by property, user name, mobile, or remarks...",
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  isDense: true,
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
                      : rows.isEmpty
                          ? const Center(child: Text("No scheduled visits yet."))
                          : ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: rows.length,
                              itemBuilder: (_, i) {
                                final r = rows[i];
                                final p = r["property"] as Map<String, dynamic>;
                                final mobile = r["mobile"].toString();
                                final hasPhone = _toPhone(mobile).isNotEmpty;
                                final imgUrl = _buildImageUrl(p);

                                return Card(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        if (imgUrl != null)
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(8),
                                            child: Image.network(
                                              imgUrl,
                                              width: 60,
                                              height: 60,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) => const SizedBox(width: 60, height: 60, child: Icon(Icons.home)),
                                            ),
                                          )
                                        else
                                          const SizedBox(width: 60, height: 60, child: Icon(Icons.home_outlined, size: 32)),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(_safeText(p["title"], "Property"), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                                              Text("${_safeText(p["category"], "-")} • ${_safeText(p["location"], "-")}", style: const TextStyle(fontSize: 12, color: Colors.black54)),
                                              const SizedBox(height: 6),
                                              Text("Lead: ${r["user_name"]}", style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                              Row(
                                                children: [
                                                  Text(mobile, style: const TextStyle(fontSize: 12, color: Colors.black87)),
                                                  if (hasPhone) ...[
                                                    const SizedBox(width: 8),
                                                    InkWell(
                                                      onTap: () => _openWhatsApp(mobile),
                                                      child: const CircleAvatar(
                                                        radius: 14,
                                                        backgroundColor: Color(0xFF25D366),
                                                        child: Icon(Icons.chat, size: 15, color: Colors.white),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 6),
                                                    InkWell(
                                                      onTap: () => _openCall(mobile),
                                                      child: const CircleAvatar(
                                                        radius: 14,
                                                        backgroundColor: Color(0xFF1E3A8A),
                                                        child: Icon(Icons.call, size: 14, color: Colors.white),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Text("Visit: ${r["visit_dt"]}", style: const TextStyle(fontSize: 12, color: Color(0xFF0D9488), fontWeight: FontWeight.w600)),
                                              Text("Remarks: ${r["remarks"]}", style: const TextStyle(fontSize: 12, color: Colors.black54)),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
