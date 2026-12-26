import "package:flutter/material.dart";
import "../config/app_config.dart";
import "../layout/app_shell.dart";
import "../services/api_service.dart";
import "../widgets/visit_buttons.dart";

class SearchPropertiesPage extends StatefulWidget {
  const SearchPropertiesPage({super.key});

  @override
  State<SearchPropertiesPage> createState() => _SearchPropertiesPageState();
}

class _SearchPropertiesPageState extends State<SearchPropertiesPage> {
  bool _loading = true;
  String? _error;
  String _query = "";
  List<Map<String, dynamic>> _properties = [];

  @override
  void initState() {
    super.initState();
    _loadProperties();
  }

  List<dynamic> _extractList(dynamic res) {
    if (res is List) return res;
    if (res is Map) {
      if (res["data"] is List) return res["data"] as List;
      if (res["properties"] is List) return res["properties"] as List;
    }
    return [];
  }

  Future<void> _loadProperties() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiService.get("${AppConfig.searchPropertiesUrl}?all=1");
      final list = _extractList(res)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (!mounted) return;
      setState(() => _properties = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _buildImageUrl(Map<String, dynamic> p) {
    final img1 = (p["image1"] ?? "").toString().trim();
    if (img1.isNotEmpty) {
      return img1.startsWith("http") ? img1 : "${AppConfig.baseUrl}/$img1";
    }
    if (p["images"] is List && (p["images"] as List).isNotEmpty) {
      final first = (p["images"] as List).first.toString().trim();
      if (first.isNotEmpty) {
        return first.startsWith("http") ? first : "${AppConfig.baseUrl}/$first";
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = _properties.where((p) {
      if (q.isEmpty) return true;
      final fields = [
        p["title"],
        p["location"],
        p["area"],
        p["nearby_location"],
        p["category"],
        p["price"],
        p["status"],
      ];
      return fields.any((f) => (f ?? "").toString().toLowerCase().contains(q));
    }).toList();

    return AppShell(
      title: "Search Properties",
      body: RefreshIndicator(
        onRefresh: _loadProperties,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: "Search by title, location, area, category, or price...",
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
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text("Error: $_error", textAlign: TextAlign.center),
                          ),
                        )
                      : filtered.isEmpty
                          ? const Center(child: Text("No matching properties found."))
                          : ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: filtered.length,
                              itemBuilder: (_, i) {
                                final p = filtered[i];
                                final title = (p["title"] ?? "Property #${p["id"] ?? i + 1}").toString();
                                final location = (p["location"] ?? "-").toString();
                                final area = (p["area"] ?? "").toString();
                                final nearby = (p["nearby_location"] ?? "").toString();
                                final price = (p["price"] ?? "0").toString();
                                final category = (p["category"] ?? "Real Estate").toString();
                                final units = "${p["total_units"] ?? ""} ${p["units_of_measure"] ?? ""}".trim();
                                final status = (p["status"] ?? "pending").toString();
                                final imageUrl = _buildImageUrl(p);

                                final isPending = status.toLowerCase() == "pending";
                                final statusColor = isPending ? const Color(0xFFD97706) : const Color(0xFF0D9488);

                                return Card(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  clipBehavior: Clip.antiAlias,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                                                            if (imageUrl != null)
                                        GestureDetector(
                                          onTap: () => showDialog(
                                            context: context,
                                            builder: (ctx) => Dialog(
                                              insetPadding: const EdgeInsets.all(12),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Align(
                                                    alignment: Alignment.centerRight,
                                                    child: IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                                                  ),
                                                  Flexible(
                                                    child: InteractiveViewer(
                                                      maxScale: 5,
                                                      child: Image.network(imageUrl, fit: BoxFit.contain),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          child: Image.network(
                                            imageUrl,
                                            height: 150,
                                            width: double.infinity,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                                          ),
                                        ),
                                      Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    title,
                                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                                                  ),
                                                ),
                                                Text(
                                                  "₹ $price",
                                                  style: const TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w800,
                                                    color: Color(0xFF0D9488),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Row(
                                              children: [
                                                const Icon(Icons.location_on, size: 15, color: Colors.grey),
                                                const SizedBox(width: 4),
                                                Expanded(
                                                  child: Text(
                                                    area.isNotEmpty ? "$area, $location" : location,
                                                    style: const TextStyle(color: Colors.black54, fontSize: 13),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            if (nearby.isNotEmpty) ...[
                                              const SizedBox(height: 4),
                                              Text("Nearby: $nearby", style: const TextStyle(fontSize: 12, color: Colors.black54)),
                                            ],
                                                                                        if ((p["uploaded_by"] ?? "").toString().isNotEmpty) ...[
                                              const SizedBox(height: 4),
                                              Text("Uploaded by: ${p["uploaded_by"]}", style: const TextStyle(fontSize: 12, color: Colors.black54)),
                                            ],
                                            VisitButtons(property: p),
                                            const SizedBox(height: 8),
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text(
                                                  units.isNotEmpty ? "$category • $units" : category,
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                    color: Color(0xFF1E3A8A),
                                                  ),
                                                ),
                                                Chip(
                                                  label: Text(
                                                    status.toUpperCase(),
                                                    style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold),
                                                  ),
                                                  backgroundColor: statusColor.withValues(alpha: 0.12),
                                                  side: BorderSide.none,
                                                  visualDensity: VisualDensity.compact,
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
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
