import "dart:convert";
import "package:flutter/material.dart";
import "package:http/http.dart" as http;
import "package:shared_preferences/shared_preferences.dart";
import "../pages/payments_page.dart";
import "../pages/sales_page.dart";
import "../pages/categories_page.dart";
import "../pages/about_page.dart";

const Color navy = Color(0xFF062B55);
const Color teal = Color(0xFF12A8B0);
const Color pageBg = Color(0xFFF3F7FC);
const String _companyUrl = "https://kirbilifesciences.com/urban-estates-api/company.php";

final ValueNotifier<Map<String, String>> company = ValueNotifier({});
bool _companyLoaded = false;

Future<void> loadCompany() async {
  _companyLoaded = true;
  try {
    final res = await http.get(Uri.parse(_companyUrl));
    final data = jsonDecode(res.body)["data"];
    if (data is Map) {
      company.value = data.map((k, v) => MapEntry("$k", "${v ?? ""}"));
    }
  } catch (_) {
    _companyLoaded = false;
  }
}

class AppShell extends StatelessWidget {
  final String title;
  final Widget body;

  const AppShell({super.key, required this.title, required this.body});

  static const _tabs = ["/dashboard", "/search-properties", "/my-properties", "/my-leads"];

  ThemeData _theme() {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: navy, primary: navy, secondary: teal, surface: Colors.white),
      scaffoldBackgroundColor: pageBg,
      cardTheme: CardThemeData(color: Colors.white, elevation: 2, shadowColor: Colors.black26, shape: shape),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(backgroundColor: navy, foregroundColor: Colors.white, shape: shape),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(foregroundColor: navy, shape: shape),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _item(BuildContext context, IconData icon, String label, {String? route, Widget? page, double indent = 16}) {
    final selected = route != null && ModalRoute.of(context)?.settings.name == route;
    return ListTile(
      contentPadding: EdgeInsets.only(left: indent, right: 16),
      selected: selected,
      selectedTileColor: const Color(0xFFDBEAFE),
      leading: Icon(icon, color: navy),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        Navigator.pop(context);
        if (page != null) {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => page));
        } else if (!selected) {
          Navigator.pushReplacementNamed(context, route!);
        }
      },
    );
  }

  Widget _masterData(BuildContext context) {
    const masterTitles = ["Manage Logins", "Property Categories", "Categories", "Property Types", "Payments/Receipts", "Sales", "Company Details", "About"];
    return ExpansionTile(
      initiallyExpanded: masterTitles.contains(title),
      leading: const Icon(Icons.storage, color: navy),
      title: const Text("Master Data"),
      children: [
        _item(context, Icons.groups, "Logins", route: "/master-data", indent: 32),
        _item(context, Icons.category, "Property Categories", page: const CategoriesPage(), indent: 32),
        _item(context, Icons.receipt_long, "Payments/Receipts", page: const PaymentsPage(), indent: 32),
        _item(context, Icons.point_of_sale, "Sales", page: const SalesPage(), indent: 32),
        _item(context, Icons.business, "Company Details", page: const CompanyDetailsPage(), indent: 32),
        _item(context, Icons.info_outline, "About", page: const AboutAppPage(), indent: 32),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = ModalRoute.of(context)?.settings.name;
    final index = _tabs.indexOf(current ?? "");
    if (!_companyLoaded) loadCompany();

    return Theme(
      data: _theme(),
      child: Scaffold(
        appBar: AppBar(
          title: ValueListenableBuilder<Map<String, String>>(
            valueListenable: company,
            builder: (_, c, __) => Text(
              title == "URBAN ESTATE" ? (c["name"] ?? title) : title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          centerTitle: true,
          backgroundColor: navy,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: "Logout",
              onPressed: () => Navigator.pushReplacementNamed(context, "/login"),
            ),
          ],
        ),
        drawer: Drawer(
          backgroundColor: Colors.white,
          child: FutureBuilder<SharedPreferences>(
            future: SharedPreferences.getInstance(),
            builder: (ctx, snap) {
              final admin = (snap.data?.getString("user_role") ?? "").trim().toLowerCase() == "admin";
              return ListView(
                padding: EdgeInsets.zero,
                children: [
                  DrawerHeader(
                    decoration: const BoxDecoration(gradient: LinearGradient(colors: [navy, Color(0xFF0B5C8E)])),
                    child: ValueListenableBuilder<Map<String, String>>(
                      valueListenable: company,
                      builder: (_, c, __) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          const Icon(Icons.apartment, color: Colors.white, size: 32),
                          const SizedBox(height: 4),
                          Text(c["name"] ?? "URBAN ESTATE", maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                          Text(c["mobile"] ?? "Real Estate Management App", style: const TextStyle(color: Colors.white70, fontSize: 13)),
                          if (c["address"] != null)
                            Text(c["address"]!, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                  _item(context, Icons.dashboard, "Dashboard", route: "/dashboard"),
                  if (admin) _masterData(context),
                  _item(context, Icons.search, "Search Properties", route: "/search-properties"),
                  _item(context, Icons.home_work, "My Properties", route: "/my-properties"),
                  _item(context, Icons.people, "My Leads", route: "/my-leads"),
                  _item(context, Icons.account_balance_wallet, "My Earnings", route: "/my-earnings"),
                  _item(context, Icons.person, "My Profile", route: "/profile"),
                ],
              );
            },
          ),
        ),
        body: body,
        bottomNavigationBar: Builder(
          builder: (ctx) => BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.white,
            selectedItemColor: navy,
            unselectedItemColor: Colors.blueGrey,
            currentIndex: index < 0 ? 4 : index,
            onTap: (i) {
              if (i == 4) {
                Scaffold.of(ctx).openDrawer();
              } else if (i != index) {
                Navigator.pushReplacementNamed(context, _tabs[i]);
              }
            },
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
              BottomNavigationBarItem(icon: Icon(Icons.search), label: "Search"),
              BottomNavigationBarItem(icon: Icon(Icons.home_work), label: "Properties"),
              BottomNavigationBarItem(icon: Icon(Icons.people), label: "Leads"),
              BottomNavigationBarItem(icon: Icon(Icons.more_horiz), label: "More"),
            ],
          ),
        ),
      ),
    );
  }
}

class CompanyDetailsPage extends StatefulWidget {
  const CompanyDetailsPage({super.key});

  @override
  State<CompanyDetailsPage> createState() => _CompanyDetailsPageState();
}

class _CompanyDetailsPageState extends State<CompanyDetailsPage> {
  final _name = TextEditingController();
  final _mobile = TextEditingController();
  final _address = TextEditingController();
  final _password = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await loadCompany();
    if (!mounted) return;
    _name.text = company.value["name"] ?? "";
    _mobile.text = company.value["mobile"] ?? "";
    _address.text = company.value["address"] ?? "";
  }

  @override
  void dispose() {
    _name.dispose();
    _mobile.dispose();
    _address.dispose();
    _password.dispose();
    super.dispose();
  }

  void _message(String text) {
    showDialog(context: context, builder: (_) => AlertDialog(content: Text(text)));
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final res = await http.post(
        Uri.parse(_companyUrl),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "name": _name.text.trim(),
          "mobile": _mobile.text.trim(),
          "address": _address.text.trim(),
          "admin_mobile": prefs.getString("user_mobile") ?? "",
          "password": _password.text.trim(),
        }),
      );
      final data = jsonDecode(res.body);
      if (data["success"] == true) {
        await loadCompany();
        _password.clear();
        if (mounted) _message("Company details saved");
      } else {
        if (mounted) _message("${data["message"] ?? "Save failed"}");
      }
    } catch (e) {
      if (mounted) _message("Failed: $e");
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: "Company Details",
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(controller: _name, decoration: const InputDecoration(labelText: "Company Name", border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _mobile, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: "Mobile Number", border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _address, maxLines: 3, decoration: const InputDecoration(labelText: "Address", border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _password, obscureText: true, decoration: const InputDecoration(labelText: "Admin Password", border: OutlineInputBorder())),
          const SizedBox(height: 20),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: navy, foregroundColor: Colors.white),
            onPressed: _saving ? null : _submit,
            child: Text(_saving ? "Saving..." : "Submit"),
          ),
        ],
      ),
    );
  }
}

class AboutAppPage extends StatelessWidget {
  const AboutAppPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppShell(
      title: "About",
      body: Padding(
        padding: EdgeInsets.all(12),
        child: Card(
          child: ListTile(
            leading: Icon(Icons.info_outline, color: navy),
            title: Text("URBAN ESTATE"),
            subtitle: Text("Real Estate Management App"),
          ),
        ),
      ),
    );
  }
}
