import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";
import "../pages/payments_page.dart";
import "../pages/sales_page.dart";
import "../pages/categories_page.dart";

class AppShell extends StatelessWidget {
  final String title;
  final Widget body;

  const AppShell({super.key, required this.title, required this.body});

  Widget _menuItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String route,
    required String? currentRoute,
  }) {
    final selected = currentRoute == route;
    const activeBg = Color(0xFFDBEAFE);
    const activeFg = Color(0xFF1E3A8A);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: selected ? activeBg : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: ListTile(
        selected: selected,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        leading: Icon(icon, color: selected ? activeFg : Colors.black54),
        title: Text(
          label,
          style: TextStyle(
            color: selected ? activeFg : Colors.black87,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        onTap: () {
          Navigator.pop(context);
          if (!selected) {
            Navigator.pushReplacementNamed(context, route);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentRoute = ModalRoute.of(context)?.settings.name;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Colors.blueGrey.shade900,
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
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(color: Colors.blueGrey.shade900),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(Icons.apartment, color: Colors.white, size: 42),
                  SizedBox(height: 8),
                  Text(
                    "Dzitalinfo Real Estate",
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    "Admin / Agent Portal",
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            _menuItem(context, icon: Icons.dashboard, label: "Dashboard", route: "/dashboard", currentRoute: currentRoute),
                        FutureBuilder<SharedPreferences>(
              future: SharedPreferences.getInstance(),
              builder: (_, snap) => (snap.data?.getString("user_role") ?? "").trim().toLowerCase() == "admin"
                  ? _menuItem(context, icon: Icons.admin_panel_settings, label: "Master Data (Logins)", route: "/master-data", currentRoute: currentRoute)
                  : const SizedBox.shrink(),
            ),
                        FutureBuilder<SharedPreferences>(
              future: SharedPreferences.getInstance(),
              builder: (ctx, snap) => snap.data?.getString("user_role") == "admin"
                  ? ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 26),
                      leading: const Icon(Icons.point_of_sale, color: Colors.black54),
                      title: const Text("Sales"),
                      onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const SalesPage())),
                    )
                  : const SizedBox.shrink(),
            ),
                        FutureBuilder<SharedPreferences>(
              future: SharedPreferences.getInstance(),
              builder: (ctx, snap) => snap.data?.getString("user_role") == "admin"
                  ? ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 26),
                      leading: const Icon(Icons.category, color: Colors.black54),
                      title: const Text("Categories"),
                      onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const CategoriesPage())),
                    )
                  : const SizedBox.shrink(),
            ),
            _menuItem(context, icon: Icons.search, label: "Search Properties", route: "/search-properties", currentRoute: currentRoute),
            _menuItem(context, icon: Icons.home_work, label: "My Properties", route: "/my-properties", currentRoute: currentRoute),
            _menuItem(context, icon: Icons.people, label: "My Leads", route: "/my-leads", currentRoute: currentRoute),
            _menuItem(context, icon: Icons.account_balance_wallet, label: "My Earnings", route: "/my-earnings", currentRoute: currentRoute),
                        FutureBuilder<SharedPreferences>(
              future: SharedPreferences.getInstance(),
              builder: (ctx, snap) => snap.data?.getString("user_role") == "admin"
                  ? ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 26),
                      leading: const Icon(Icons.receipt_long, color: Colors.black54),
                      title: const Text("Payments/Receipts"),
                      onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const PaymentsPage())),
                    )
                  : const SizedBox.shrink(),
            ),
            _menuItem(context, icon: Icons.person, label: "My Profile", route: "/profile", currentRoute: currentRoute),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Color(0xFFDC2626)),
              title: const Text("Logout", style: TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w600)),
              onTap: () => Navigator.pushReplacementNamed(context, "/login"),
            ),
          ],
        ),
      ),
      body: body,
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(12),
        color: Colors.blueGrey.shade900,
        child: const Text(
          "© 2026 Dzitalinfo Projects • Real Estate App",
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ),
    );
  }
}
