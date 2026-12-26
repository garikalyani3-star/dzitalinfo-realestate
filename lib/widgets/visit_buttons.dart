import "dart:convert";
import "package:flutter/material.dart";
import "package:http/http.dart" as http;
import "package:shared_preferences/shared_preferences.dart";
import "package:share_plus/share_plus.dart";

const String _base = "https://kirbilifesciences.com/urban-estates-api";

class VisitButtons extends StatelessWidget {
  final Map property;
  const VisitButtons({super.key, required this.property});

  String _text(String key) => (property[key] ?? "").toString().trim();

  void _message(BuildContext context, String text) {
    showDialog(context: context, builder: (_) => AlertDialog(content: Text(text)));
  }

  Future<void> _saveVisit(DateTime date, TimeOfDay time, String remarks) async {
    final prefs = await SharedPreferences.getInstance();
    final mobile = prefs.getString("user_mobile") ?? "";
    final name = prefs.getString("user_name") ?? "";
    String two(int n) => n.toString().padLeft(2, "0");

    final res = await http.post(
      Uri.parse("$_base/visits.php"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "action": "schedule_visit",
        "property_id": int.tryParse(_text("id")) ?? 0,
        "user_name": name.isNotEmpty ? name : mobile,
        "mobile_number": mobile,
        "visit_date": "${date.year}-${two(date.month)}-${two(date.day)}",
        "visit_time": "${two(time.hour)}:${two(time.minute)}",
        "details": remarks,
        "uploaded_by": _text("uploaded_by"),
      }),
    );

    final data = jsonDecode(res.body);
    if (data is! Map || data["success"] != true) {
      throw Exception(data is Map ? data["message"] : "Visit not saved");
    }
  }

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
    final remarksCtrl = TextEditingController();
    DateTime? date;
    TimeOfDay? time;
    bool saving = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text("Schedule visit"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: remarksCtrl, maxLines: 3, decoration: const InputDecoration(labelText: "Remarks", border: OutlineInputBorder())),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_today),
                  label: Text(date == null ? "Select date" : "${date!.day}-${date!.month}-${date!.year}"),
                  onPressed: () async {
                    final picked = await showDatePicker(context: ctx, initialDate: DateTime.now(), firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)));
                    if (picked != null && ctx.mounted) setState(() => date = picked);
                  },
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.access_time),
                  label: Text(time == null ? "Select time" : time!.format(ctx)),
                  onPressed: () async {
                    final picked = await showTimePicker(context: ctx, initialTime: TimeOfDay.now());
                    if (picked != null && ctx.mounted) setState(() => time = picked);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (date == null || time == null) {
                        _message(ctx, "Select date and time");
                        return;
                      }
                      setState(() => saving = true);
                      try {
                        await _saveVisit(date!, time!, remarksCtrl.text.trim());
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        if (!ctx.mounted) return;
                        setState(() => saving = false);
                        _message(ctx, "Failed: $e");
                      }
                    },
              child: const Text("Save visit"),
            ),
          ],
        ),
      ),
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
      await _saveVisit(DateTime.now(), TimeOfDay.now(), "by visit mobile");
      if (!context.mounted) return;
      showDialog(
        context: context,
        builder: (_) => AlertDialog(title: const Text("Owner mobile number"), content: SelectableText(number, style: const TextStyle(fontSize: 22))),
      );
    } catch (e) {
      if (context.mounted) _message(context, "Failed: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 8,
        children: [
          ElevatedButton.icon(onPressed: () => _scheduleVisit(context), icon: const Icon(Icons.event), label: const Text("Schedule visit")),
          OutlinedButton.icon(onPressed: () => _mobileVisit(context), icon: const Icon(Icons.phone), label: const Text("Mobile visit")),
                    IconButton(
            icon: const Icon(Icons.share),
            tooltip: "Share",
            onPressed: () {
              final image = _text("image1");
              Share.share([
                _text("title"),
                "Price: ₹ ${_text("price")}",
                "Location: ${_text("area")}, ${_text("location")}",
                if (image.isNotEmpty) Uri.encodeFull(image.startsWith("http") ? image : "$_base/$image"),
              ].join("\n"));
            },
          ),
        ],
      ),
    );
  }
}
