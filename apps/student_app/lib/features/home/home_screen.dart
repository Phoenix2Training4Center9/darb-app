import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/offline/local_db.dart';
import '../../core/theme/darb_theme.dart';
import '../academy/academy_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onToggleLocale;
  const HomeScreen({super.key, required this.onToggleLocale});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tabIndex = 0;
  List<Map<String, dynamic>> _cachedLessons = [];

  @override
  void initState() {
    super.initState();
    _loadOffline();
  }

  Future<void> _loadOffline() async {
    final rows = await LocalDb.getCachedLessons();
    if (mounted) setState(() => _cachedLessons = rows);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildDashboard(),
      const AcademyScreen(),
      _buildOfflinePage(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('دَرْب | DARB', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.language), onPressed: widget.onToggleLocale),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => Supabase.instance.client.auth.signOut(),
          ),
        ],
      ),
      body: pages[_tabIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) {
          setState(() => _tabIndex = i);
          if (i == 2) _loadOffline();
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), label: 'الأكاديمية'),
          NavigationDestination(icon: Icon(Icons.offline_pin_outlined), label: 'المحفوظات'),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    final user = Supabase.instance.client.auth.currentUser;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [DarbTheme.deepBlue, DarbTheme.primaryBlue]),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('مرحباً بك في دَرْب', style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 13)),
              const SizedBox(height: 6),
              Text(user?.email ?? 'طالب الشهادة السودانية', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('طريقك نحو فهم أفضل ونتائج أقوى', style: TextStyle(color: DarbTheme.lightBlue, fontSize: 13)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            leading: const Icon(Icons.cloud_done_outlined, color: DarbTheme.primaryBlue),
            title: const Text('اتصال Supabase مفعّل'),
            subtitle: const Text('جاهز للمزامنة وتنزيل المواد'),
          ),
        ),
      ],
    );
  }

  Widget _buildOfflinePage() {
    if (_cachedLessons.isEmpty) {
      return const Center(child: Text('لا توجد دروس محفوظة دون إنترنت حتى الآن.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _cachedLessons.length,
      itemBuilder: (context, i) {
        final item = _cachedLessons[i];
        return Card(
          child: ListTile(
            title: Text(item['title_ar'] ?? ''),
            subtitle: Text(item['subject_name'] ?? ''),
            trailing: const Icon(Icons.check_circle, color: Colors.green),
          ),
        );
      },
    );
  }
}
