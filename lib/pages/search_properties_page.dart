import "dart:convert";
import "package:flutter/material.dart";
import "package:http/http.dart" as http;
import "package:shared_preferences/shared_preferences.dart";
import "package:url_launcher/url_launcher.dart";
import "../config/app_config.dart";
import "../layout/app_shell.dart";
import "../services/api_service.dart";
import "../widgets/visit_buttons.dart";

const Color _navy = Color(0xFF062B55);
const Color _teal = Color(0xFF12A8B0);
const double _maxPrice = 50000000;

String _price(dynamic value) {
  final n = num.tryParse("${value ?? ""}".replaceAll(",", ""));
  if (n == null) return "₹ ${value ?? "-"}";
  String short(num x) => x.toStringAsFixed(2).replaceAll(RegExp(r"\.?0+$"), "");
  if (n >= 10000000) return "₹ ${short(n / 10000000)} Cr";
  if (n >= 100000) return "₹ ${short(n / 100000)} Lakh";
  return "₹ ${n.toInt()}";
}

Widget _row(IconData icon, String text) {
  if (text.trim().isEmpty) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Icon(icon, size: 16, color: _teal),
        const SizedBox(width: 6),
        Expanded(child: Text(text.trim(), style: const TextStyle(fontSize: 13))),
      ],
    ),
  );
}

void _showImage(BuildContext context, String url) {
  showDialog(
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
          Flexible(child: InteractiveViewer(maxScale: 5, child: Image.network(url))),
        ],
      ),
    ),
  );
}

class SearchPropertiesPage extends StatefulWidget {
  const SearchPropertiesPage({super.key});

  @override
  State<SearchPropertiesPage> createState() => _SearchPropertiesPageState();
}

class _SearchPropertiesPageState extends State<SearchPropertiesPage> {
  bool _loading = true;
  String? _error;
  String _query = "";
  String _category = "All";
  RangeValues _range = const RangeValues(0, _maxPrice);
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
      final list = _extractList(res).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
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
    var img = (p["image1"] ?? "").toString().trim();
    if (img.isEmpty && p["images"] is List && (p["images"] as List).isNotEmpty) {
      img = (p["images"] as List).first.toString().trim();
    }
    if (img.isEmpty) return null;
    return img.startsWith("http") ? img : "${AppConfig.baseUrl}/$img";
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final categories = [
      "All",
      ...{for (final p in _properties) (p["category"] ?? "").toString().trim()}.where((c) => c.isNotEmpty),
    ];
    final filtered = _properties.where((p) {
      if (_category != "All" && (p["category"] ?? "").toString().trim() != _category) return false;
      final price = num.tryParse("${p["price"]}".replaceAll(",", ""));
      if (price != null && (price < _range.start || (_range.end < _maxPrice && price > _range.end))) return false;
      return q.isEmpty ||
          ["title", "location", "area", "nearby_location", "category"].any((k) => (p[k] ?? "").toString().toLowerCase().contains(q));
    }).toList();

    return AppShell(
      title: "Search Properties",
      body: RefreshIndicator(
        onRefresh: _loadProperties,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: "Search location...",
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              "Price Range: ${_price(_range.start)} - ${_price(_range.end)}${_range.end >= _maxPrice ? "+" : ""}",
              style: const TextStyle(fontWeight: FontWeight.w700, color: _navy),
            ),
            RangeSlider(
              values: _range,
              max: _maxPrice,
              divisions: 100,
              activeColor: _navy,
              onChanged: (v) => setState(() => _range = v),
            ),
            Row(
              children: [
                const Expanded(child: Text("Property Type", style: TextStyle(fontWeight: FontWeight.w700, color: _navy))),
                DropdownButton<String>(
                  value: categories.contains(_category) ? _category : "All",
                  items: [for (final c in categories) DropdownMenuItem(value: c, child: Text(c))],
                  onChanged: (v) => setState(() => _category = v ?? "All"),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_error != null)
              Text("Error: $_error")
            else if (filtered.isEmpty)
              const Center(child: Text("No matching properties found."))
            else
              for (final p in filtered) _propertyCard(p),
          ],
        ),
      ),
    );
  }

  Widget _propertyCard(Map<String, dynamic> p) {
    final imageUrl = _buildImageUrl(p);
    final place = [p["area"], p["location"]].map((x) => (x ?? "").toString()).where((x) => x.isNotEmpty).join(", ");
    final size = "${p["total_units"] ?? ""} ${p["units_of_measure"] ?? ""}".trim();

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => PropertyDetailsPage(property: p, imageUrl: imageUrl)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              GestureDetector(
                onTap: imageUrl == null ? null : () => _showImage(context, imageUrl),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    imageUrl ?? "",
                    width: 120,
                    height: 95,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(width: 120, height: 95, color: Colors.black12, child: const Icon(Icons.home)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_price(p["price"]), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: _navy)),
                    _row(Icons.location_on, place),
                    Row(
                      children: [
                        Expanded(child: Text(size, style: const TextStyle(fontSize: 12))),
                        const CircleAvatar(
                          radius: 12,
                          backgroundColor: _navy,
                          child: Icon(Icons.arrow_forward, size: 15, color: Colors.white),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PropertyDetailsPage extends StatelessWidget {
  final Map<String, dynamic> property;
  final String? imageUrl;
  const PropertyDetailsPage({super.key, required this.property, this.imageUrl});

  String _text(String key) => (property[key] ?? "").toString().trim();

  Future<void> _contact(BuildContext context, bool whatsapp) async {
    const base = "https://kirbilifesciences.com/urban-estates-api";
    try {
      var number = "";
      for (final key in ["uploaded_by_mobile", "owner_mobile", "uploaded_by"]) {
        if (RegExp(r"^\d{10,}$").hasMatch(_text(key))) {
          number = _text(key);
          break;
        }
      }
      if (number.isEmpty) {
        final res = await http.get(Uri.parse("$base/users.php"));
        final body = jsonDecode(res.body);
        for (final u in (body is List ? body : body["data"] ?? [])) {
          if ("${u["username"]}".toLowerCase() == _text("uploaded_by").toLowerCase()) {
            number = "${u["mobile"] ?? ""}";
          }
        }
      }
      if (number.length < 10) throw "Owner mobile number not available";
      number = number.substring(number.length - 10);

      final prefs = await SharedPreferences.getInstance();
      final mobile = prefs.getString("user_mobile") ?? "";
      final now = DateTime.now();
      await http.post(
        Uri.parse("$base/visits.php"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "action": "schedule_visit",
          "property_id": int.tryParse(_text("id")) ?? 0,
          "user_name": prefs.getString("user_name") ?? mobile,
          "mobile_number": mobile,
          "visit_date": now.toString().substring(0, 10),
          "visit_time": now.toString().substring(11, 16),
          "details": "by visit mobile",
          "uploaded_by": _text("uploaded_by"),
        }),
      );
      await launchUrl(
        Uri.parse(whatsapp ? "https://wa.me/91$number" : "tel:$number"),
        mode: LaunchMode.externalApplication,
      );
    } catch (e) {
      if (context.mounted) {
        showDialog(context: context, builder: (_) => AlertDialog(content: Text("$e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    const heading = TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _navy);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text("Property Details"), backgroundColor: _navy, foregroundColor: Colors.white),
      body: ListView(
        children: [
          if (url != null)
            GestureDetector(
              onTap: () => _showImage(context, url),
              child: Image.network(
                url,
                height: 240,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_price(property["price"]), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _navy)),
                Text(_text("title"), style: heading),
                _row(Icons.location_on, "${_text("area")} ${_text("location")}"),
                _row(Icons.near_me, _text("nearby_location")),
                _row(Icons.square_foot, "${_text("total_units")} ${_text("units_of_measure")}"),
                _row(Icons.category, _text("category")),
                if (_text("description").isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text("About Property", style: heading),
                  Text(_text("description")),
                ],
                const SizedBox(height: 10),
                const Text("Owner Details", style: heading),
                _row(Icons.person, _text("uploaded_by")),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: _navy),
                        onPressed: () => _contact(context, false),
                        icon: const Icon(Icons.call),
                        label: const Text("Call"),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: Colors.green),
                        onPressed: () => _contact(context, true),
                        icon: const Icon(Icons.chat),
                        label: const Text("WhatsApp"),
                      ),
                    ),
                  ],
                ),
                VisitButtons(property: property),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
