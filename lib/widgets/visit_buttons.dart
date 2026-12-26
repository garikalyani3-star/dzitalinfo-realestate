import "dart:convert";
import "package:flutter/material.dart";
import "package:http/http.dart" as http;
import "package:shared_preferences/shared_preferences.dart";
import "package:share_plus/share_plus.dart";

const String _base = "https://kirbilifesciences.com/urban-estates-api";
const Color _navy = Color(0xFF062B55);
const Color _teal = Color(0xFF12A8B0);

String _two(int n) => n.toString().padLeft(2, "0");

void _message(BuildContext context, String text) {
  showDialog(context: context, builder: (_) => AlertDialog(content: Text(text)));
}

Future<void> _saveVisit(Map property, DateTime when, String remarks) async {
  final prefs = await SharedPreferences.getInstance();
  final mobile = prefs.getString("user_mobile") ?? "";
  final name = prefs.getString("user_name") ?? "";

  final res = await http.post(
    Uri.parse("$_base/visits.php"),
    headers: {"Content-Type": "application/json"},
    body: jsonEncode({
      "action": "schedule_visit",
      "property_id": int.tryParse("${property["id"]}") ?? 0,
      "user_name": name.isNotEmpty ? name : mobile,
      "mobile_number": mobile,
      "visit_date": "${when.year}-${_two(when.month)}-${_two(when.day)}",
      "visit_time": "${_two(when.hour)}:${_two(when.minute)}",
      "details": remarks,
      "uploaded_by": "${property["uploaded_by"] ?? ""}".trim(),
    }),
  );

  final data = jsonDecode(res.body);
  if (data is! Map || data["success"] != true) {
    throw Exception(data is Map ? data["message"] : "Visit not saved");
  }
}

class VisitButtons extends StatelessWidget {
  final Map property;
  const VisitButtons({super.key, required this.property});

  String _text(String key) => (property[key] ?? "").toString().trim();

  Future<String> _ownerNumber() async {
    for (final key in ["uploaded_by_mobile", "owner_mobile", "uploaded_by"]) {
      if (RegExp(r"^\d{10,}$").hasMatch(_text(key))) return _text(key);
    }
    final uploader = _text("uploaded_by").toLowerCase();
    if (uploader.isEmpty) return "";

    final res = await http.get(Uri.parse("$_base/users.php"));
    final body = jsonDecode(res.body);
    final list = body is List ? body : (body["data"] ?? body["users"] ?? []);
    for (final user in list) {
      if ("${user["username"]}".trim().toLowerCase() == uploader) {
        return "${user["mobile"] ?? ""}".trim();
      }
    }
    return "";
  }

  Future<void> _scheduleVisit(BuildContext context) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ScheduleVisitPage(property: property)),
    );
    if (saved == true && context.mounted) _message(context, "Visit saved");
  }

  Future<void> _mobileVisit(BuildContext context) async {
    try {
      final number = await _ownerNumber();
      if (!context.mounted) return;
      if (number.isEmpty) {
        _message(context, "Owner mobile number not available");
        return;
      }
      await _saveVisit(property, DateTime.now(), "by visit mobile");
      if (!context.mounted) return;
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("Owner mobile number"),
          content: SelectableText(number, style: const TextStyle(fontSize: 22)),
        ),
      );
    } catch (e) {
      if (context.mounted) _message(context, "Failed: $e");
    }
  }

    Future<void> _share() async {
    final desc = _text("fullDesc").isNotEmpty ? _text("fullDesc") : _text("shortDesc");
    final details = [
      _text("title"),
      "Price: ₹ ${_text("price")}",
      "Category: ${_text("category")}",
      "Size: ${_text("total_units")} ${_text("units_of_measure")}",
      "Location: ${_text("area")}, ${_text("location")}",
      if (_text("nearby_location").isNotEmpty) "Nearby: ${_text("nearby_location")}",
      if (desc.isNotEmpty) "Details: $desc",
    ].join("\n");

    final image = _text("image1").replaceAll("\\", "/");
    if (image.isNotEmpty) {
      try {
        final url = image.startsWith("http") ? image : "$_base/$image";
        final res = await http.get(Uri.parse(Uri.encodeFull(url)));
        if (res.statusCode == 200) {
          final type = image.toLowerCase().endsWith(".png") ? "image/png" : "image/jpeg";
          await Share.shareXFiles([XFile.fromData(res.bodyBytes, mimeType: type)], text: details);
          return;
        }
      } catch (_) {}
    }
    await Share.share(details);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 8,
        children: [
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: _navy, foregroundColor: Colors.white),
            onPressed: () => _scheduleVisit(context),
            icon: const Icon(Icons.event),
            label: const Text("Schedule visit"),
          ),
          OutlinedButton.icon(
            onPressed: () => _mobileVisit(context),
            icon: const Icon(Icons.phone),
            label: const Text("Mobile visit"),
          ),
          IconButton(icon: const Icon(Icons.share), tooltip: "Share", onPressed: _share),
        ],
      ),
    );
  }
}

class ScheduleVisitPage extends StatefulWidget {
  final Map property;
  const ScheduleVisitPage({super.key, required this.property});

  @override
  State<ScheduleVisitPage> createState() => _ScheduleVisitPageState();
}

class _ScheduleVisitPageState extends State<ScheduleVisitPage> {
  final _remarks = TextEditingController();
  final DateTime _today = DateUtils.dateOnly(DateTime.now());
  late DateTime _date = _today;
  int? _hour;
  bool _saving = false;

  static const Map<int, String> _slots = {
    9: "09:00 AM",
    11: "11:00 AM",
    14: "02:00 PM",
    16: "04:00 PM",
    18: "06:00 PM",
  };

  @override
  void dispose() {
    _remarks.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_hour == null) {
      _message(context, "Select time");
      return;
    }
    final when = DateTime(_date.year, _date.month, _date.day, _hour!);
    if (when.isBefore(DateTime.now())) {
      _message(context, "Select a future time");
      return;
    }
    setState(() => _saving = true);
    try {
      await _saveVisit(widget.property, when, _remarks.text.trim());
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _message(context, "Failed: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Schedule Site Visit"),
        backgroundColor: _navy,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Theme(
            data: Theme.of(context).copyWith(colorScheme: const ColorScheme.light(primary: _teal)),
            child: CalendarDatePicker(
              initialDate: _date,
              firstDate: _today,
              lastDate: _today.add(const Duration(days: 365)),
              onDateChanged: (d) => setState(() => _date = d),
            ),
          ),
          const Text("Select Time", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _navy)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final slot in _slots.entries)
                ChoiceChip(
                  label: Text(slot.value),
                  selected: _hour == slot.key,
                  selectedColor: _navy,
                  showCheckmark: false,
                  labelStyle: TextStyle(color: _hour == slot.key ? Colors.white : _navy),
                  onSelected: (_) => setState(() => _hour = slot.key),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _remarks,
            maxLines: 3,
            decoration: const InputDecoration(labelText: "Remarks", border: OutlineInputBorder()),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 48,
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _navy),
              onPressed: _saving ? null : _confirm,
              child: Text(_saving ? "Please wait..." : "Confirm Visit"),
            ),
          ),
        ],
      ),
    );
  }
}
