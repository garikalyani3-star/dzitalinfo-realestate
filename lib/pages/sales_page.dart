import "dart:convert";
import "package:flutter/material.dart";
import "package:http/http.dart" as http;
import "../layout/app_shell.dart";

const String _base = "https://kirbilifesciences.com/urban-estates-api";

class SalesPage extends StatefulWidget {
  const SalesPage({super.key});

  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  static const _labels = {
    "sno": "Sno",
    "project_type": "Project Type",
    "plot_no": "Plot No",
    "date": "Date",
    "customer_name": "Customer Name",
    "father_name": "Father Name",
    "occupation": "Occupation",
    "date_of_birth": "Date Of Birth",
    "age": "Age",
    "address": "Address",
    "aadhar_no": "Aadhar No",
    "pan_no": "Pan No",
    "email": "Email",
    "ph_mobile": "Ph Mobile",
    "nominee_name": "Nominee Name",
    "relationship": "Relationship",
    "plot_site_area": "Plot Site Area",
    "cost_per_sqyd": "Cost Per Sqyd",
    "cost_of_plot": "Cost Of Plot",
    "remark": "Remark",
  };

  final _c = {for (final k in _labels.keys) k: TextEditingController()};
  List _projects = [];
  List _members = [];
  List _customers = [];
  String? _projectId;
  String? _memberId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<List> _getList(String file) async {
    try {
      final res = await http.get(Uri.parse("$_base/$file"));
      final body = jsonDecode(res.body);
      return body is List ? body : body["data"] as List;
    } catch (_) {
      return [];
    }
  }

  Future<void> _load() async {
    final results = await Future.wait([
      _getList("get_properties.php?all=1"),
      _getList("marketform.php"),
      _getList("register_customers.php"),
    ]);
    if (!mounted) return;
    setState(() {
      _projects = results[0];
      _members = results[1];
      _customers = results[2];
    });
  }

  void _message(String text) {
    showDialog(context: context, builder: (_) => AlertDialog(content: SingleChildScrollView(child: Text(text))));
  }

  Map? _find(List list, String? id) {
    for (final item in list) {
      if ("${item["id"]}" == id) return item as Map;
    }
    return null;
  }

  String _memberName(Map? m) => "${m?["marketer_name"] ?? m?["name"] ?? ""}";

  Future<void> _pickDate(String key) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: key == "date" ? DateTime.now() : DateTime(2000),
      firstDate: DateTime(1920),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    _c[key]!.text = picked.toIso8601String().substring(0, 10);
    if (key == "date_of_birth") {
      final now = DateTime.now();
      var age = now.year - picked.year;
      if (now.month < picked.month || (now.month == picked.month && now.day < picked.day)) age--;
      _c["age"]!.text = "$age";
    }
  }

  void _total() {
    final area = double.tryParse(_c["plot_site_area"]!.text) ?? 0;
    final rate = double.tryParse(_c["cost_per_sqyd"]!.text) ?? 0;
    _c["cost_of_plot"]!.text = (area * rate).toStringAsFixed(2);
  }

  Future<void> _save() async {
    const required = ["date", "customer_name", "date_of_birth", "ph_mobile", "plot_site_area", "cost_per_sqyd"];
    if (_projectId == null || required.any((k) => _c[k]!.text.trim().isEmpty)) {
      _message("Select Project and fill: ${required.map((k) => _labels[k]).join(", ")}");
      return;
    }
    setState(() => _saving = true);
    try {
      final body = {for (final e in _c.entries) e.key: e.value.text.trim()};
      if (body["sno"]!.isEmpty) body["sno"] = "0";
      body["project_id"] = _projectId!;
      body["project_name"] = "${_find(_projects, _projectId)?["title"] ?? ""}";
      body["marketing_id"] = _memberId ?? "0";
      body["marketing_name"] = _memberName(_find(_members, _memberId));
      body["commission"] = "0";

      final res = await http.post(Uri.parse("$_base/register_customers.php"), body: body);
      final data = jsonDecode(res.body);
      if (!mounted) return;
      if (data["status"] == true) {
        for (final c in _c.values) {
          c.clear();
        }
        setState(() {
          _projectId = null;
          _memberId = null;
        });
        await _load();
        if (mounted) _message("Customer registered");
      } else {
        _message("${data["message"] ?? "Failed"}");
      }
    } catch (e) {
      if (mounted) _message("Failed: $e\nCheck the list before saving again.");
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(String key) {
    final isDate = key == "date" || key == "date_of_birth";
    final isNumber = ["sno", "age", "ph_mobile", "aadhar_no", "plot_site_area", "cost_per_sqyd", "cost_of_plot"].contains(key);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: _c[key],
        readOnly: isDate,
        onTap: isDate ? () => _pickDate(key) : null,
        onChanged: key == "plot_site_area" || key == "cost_per_sqyd" ? (_) => _total() : null,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(labelText: _labels[key], border: const OutlineInputBorder()),
      ),
    );
  }

  Widget _dropdown(String hint, String? value, List items, String Function(Map) label, ValueChanged<String?> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DropdownButton<String>(
        isExpanded: true,
        hint: Text(hint),
        value: value,
        items: [
          for (final item in items)
            DropdownMenuItem(value: "${item["id"]}", child: Text(label(item as Map), overflow: TextOverflow.ellipsis)),
        ],
        onChanged: onChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: "Sales",
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _dropdown("Select Project", _projectId, _projects, (p) => "${p["id"]} - ${p["title"]}", (v) {
            setState(() => _projectId = v);
            _c["project_type"]!.text = "${_find(_projects, v)?["category"] ?? ""}";
          }),
          for (final key in _labels.keys) _field(key),
          _dropdown("Select Marketing Member", _memberId, _members, _memberName, (v) => setState(() => _memberId = v)),
          ElevatedButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? "Please wait..." : "Register Customer"),
          ),
          const SizedBox(height: 20),
          Text("Customers (${_customers.length})", style: const TextStyle(fontWeight: FontWeight.w700)),
          for (final x in _customers)
            Card(
              child: ListTile(
                title: Text("${x["customer_name"]}  •  ${x["transaction_no"]}"),
                subtitle: Text("${x["project_name"]}  •  Plot ${x["plot_no"]}  •  ₹ ${x["cost_of_plot"]}"),
                onTap: () => _message((x as Map).entries.map((e) => "${e.key}: ${e.value ?? ""}").join("\n")),
              ),
            ),
        ],
      ),
    );
  }
}
