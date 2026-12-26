import "package:flutter/material.dart";
import "../layout/app_shell.dart";
import "../services/api_service.dart";

const String _base = "https://kirbilifesciences.com/urban-estates-api";

class PaymentsPage extends StatefulWidget {
  const PaymentsPage({super.key});

  @override
  State<PaymentsPage> createState() => _PaymentsPageState();
}

class _PaymentsPageState extends State<PaymentsPage> {
  bool _loading = true;
  String? _error;
  List<dynamic> _payments = [];
  final Map<String, String> _accounts = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      try {
        final a = await ApiService.get("$_base/accounts.php");
        for (final x in (a is List ? a : a["data"])) {
          _accounts["${x["id"]}"] = "${x["account_name"] ?? x["name"] ?? ""}";
        }
      } catch (_) {}
      final res = await ApiService.get("$_base/payments.php");
      if (!mounted) return;
      setState(() {
        _payments = res["data"] as List;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = "$e");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _details(Map p) {
    final lines = p.entries
        .where((e) => e.value != null && "${e.value}".isNotEmpty)
        .map((e) => "${"${e.key}".replaceAll("_", " ").toUpperCase()}: ${e.value}")
        .join("\n");
    showDialog(
      context: context,
      builder: (_) => AlertDialog(content: SingleChildScrollView(child: SelectableText(lines))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: "Payments/Receipts",
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text("Error: $_error"))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _payments.length,
                    itemBuilder: (_, i) {
                      final p = _payments[i] as Map;
                      final account = _accounts["${p["account_id"]}"] ?? "${p["on_account_of"] ?? ""}";
                      return Card(
                        child: ListTile(
                          title: Text("${p["receipt_no"]}  •  ₹ ${p["amount"]}", style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text("$account\n${p["payment_mode"]}  •  ${p["payment_date"]}  •  ${p["transaction_type"]}"),
                          isThreeLine: true,
                          onTap: () => _details(p),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
