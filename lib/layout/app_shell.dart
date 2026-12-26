import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";
import "../pages/payments_page.dart";
import "../pages/sales_page.dart";
import "../pages/categories_page.dart";

const Color navy = Color(0xFF062B55);
const Color teal = Color(0xFF12A8B0);
const Color pageBg = Color(0xFFF3F7FC);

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

  Widget _item(BuildContext context, IconData icon, String label, {String? route, Widget? page}) {
    final selected = route != null && ModalRoute.of(context)?.settings.name == route;
    return ListTile(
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

  @override
  Widget build(BuildContext context) {
    final current = ModalRoute.of(context)?.settings.name;
    final index = _tabs.indexOf(current ?? "");

    return Theme(
      data: _theme(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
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
                  const DrawerHeader(
                    decoration: BoxDecoration(gradient: LinearGradient(colors: [navy, Color(0xFF0B5C8E)])),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Icon(Icons.apartment, color: Colors.white, size: 42),
                        SizedBox(height: 8),
                        Text("URBAN ESTATE", style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                        Text("Real Estate Management App", style: TextStyle(color: Colors.white70, fontSize: 13)),
                      ],
                    ),
                  ),
                  _item(context, Icons.dashboard, "Dashboard", route: "/dashboard"),
                  if (admin) _item(context, Icons.groups, "Master Data (Logins)", route: "/master-data"),
                  if (admin) _item(context, Icons.point_of_sale, "Sales", page: const SalesPage()),
                  if (admin) _item(context, Icons.category, "Categories", page: const CategoriesPage()),
                  _item(context, Icons.search, "Search Properties", route: "/search-properties"),
                  _item(context, Icons.home_work, "My Properties", route: "/my-properties"),
                  _item(context, Icons.people, "My Leads", route: "/my-leads"),
                  _item(context, Icons.account_balance_wallet, "My Earnings", route: "/my-earnings"),
                  if (admin) _item(context, Icons.receipt_long, "Payments/Receipts", page: const PaymentsPage()),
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
