import 'dart:async';
import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

// Aapke local files
import 'detail_screen.dart';
import 'favorites_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  // --- VARIABLES & CONTROLLERS ---
  final supabase = Supabase.instance.client;
  final List<String> categories = const [
    'All',
    'New',
    'Trending',
    'Kids',
    'DP Maker'
  ];

  String selectedCategory = 'All';
  int displayLimit = 4;
  List<String> favoriteIds = [];
  List<Map<String, dynamic>> filteredData = [];
  final Map<String, List<Map<String, dynamic>>> _categoryCache = {};

  bool isDarkMode = true;
  bool _isLoading = false;
  bool _isOnline = true;

  late AnimationController _snakeController;
  late AnimationController _refreshController;
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;

  // --- INITIALIZATION ---
  @override
  void initState() {
    super.initState();
    _initAnimations();
    _checkInitialConnectivity();
    _setupConnectivityListener();
    _loadFavorites();
    _loadTheme();

    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchData());
  }

  void _initAnimations() {
    _snakeController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _refreshController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
  }

  // --- LOGIC & NETWORK ---
  Future<void> _checkInitialConnectivity() async {
    final result = await Connectivity().checkConnectivity();
    setState(() => _isOnline = !result.contains(ConnectivityResult.none));
  }

  void _setupConnectivityListener() {
    _connectivitySubscription = Connectivity()
        .onConnectivityChanged
        .listen((List<ConnectivityResult> results) {
      bool hasInternet = !results.contains(ConnectivityResult.none);
      setState(() {
        _isOnline = hasInternet;
        if (!hasInternet) filteredData = [];
      });
      if (hasInternet) _fetchData();
    });
  }

  Future<void> _fetchData() async {
    if (!_isOnline) return;

    if (!_isLoading && _categoryCache.containsKey(selectedCategory)) {
      setState(() => filteredData = _categoryCache[selectedCategory]!);
      return;
    }

    setState(() => _isLoading = true);
    try {
      var query =
          supabase.from('prompts').select().order('id', ascending: false);

      if (selectedCategory != 'All') {
        query = supabase
            .from('prompts')
            .select()
            .eq('category', selectedCategory)
            .order('id', ascending: false);
      }

      final data = await query;
      if (mounted) {
        setState(() {
          _categoryCache[selectedCategory] =
              List<Map<String, dynamic>>.from(data);
          filteredData = _categoryCache[selectedCategory]!;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleRefresh() async {
    if (!_isOnline) return;
    _refreshController.repeat();
    setState(() {
      _isLoading = true;
      _categoryCache.clear();
      filteredData = [];
      displayLimit = 4;
    });
    await _fetchData();
    _refreshController.stop();
    _refreshController.reset();
  }

  // --- PERSISTENCE (Theme & Favorites) ---
  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => isDarkMode = prefs.getBool('isDarkMode') ?? true);
  }

  Future<void> _toggleTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => isDarkMode = !isDarkMode);
    await prefs.setBool('isDarkMode', isDarkMode);
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => favoriteIds = prefs.getStringList('my_favorites') ?? []);
  }

  Future<void> _toggleFavorite(String id) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      favoriteIds.contains(id) ? favoriteIds.remove(id) : favoriteIds.add(id);
    });
    await prefs.setStringList('my_favorites', favoriteIds);
  }

  // --- EXTERNAL LINKS ---
  void _openNetworkSettings() async {
    final Uri url = Uri.parse("package:android.settings.WIRELESS_SETTINGS");
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  Future<void> _launchUrl(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (await canLaunchUrl(url))
      await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    _snakeController.dispose();
    _refreshController.dispose();
    super.dispose();
  }

  // --- UI BUILDING ---
  @override
  Widget build(BuildContext context) {
    final bgColor = isDarkMode ? const Color(0xFF0D1117) : Colors.white;
    final textColor = isDarkMode ? Colors.white : Colors.black87;
    final cardColor = isDarkMode ? const Color(0xFF1C2128) : Colors.grey[200]!;

    return Scaffold(
      backgroundColor: bgColor,
      drawer: _buildDrawer(context),
      appBar: _buildAppBar(textColor),
      body: !_isOnline
          ? _buildNoInternetUI(textColor, bgColor)
          : SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  _buildCategoryBar(textColor),
                  if (_isLoading && filteredData.isEmpty)
                    _buildShimmerPlaceholder()
                  else if (filteredData.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 80),
                      child: Text("No items found",
                          style: TextStyle(color: textColor)),
                    )
                  else
                    _buildGrid(filteredData, cardColor),
                  if (filteredData.length > displayLimit && !_isLoading)
                    _buildLoadMoreButton(),
                  const SizedBox(height: 50),
                ],
              ),
            ),
    );
  }

  // --- WIDGET COMPONENTS ---

  AppBar _buildAppBar(Color textColor) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      toolbarHeight: 90,
      leading: Builder(
        builder: (context) => IconButton(
          icon: Icon(Icons.menu_rounded, color: textColor, size: 35),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      title: Row(
        children: [
          Image.asset('assets/images/logo.png',
              height: 45,
              errorBuilder: (c, e, s) =>
                  const Icon(Icons.flash_on, color: Colors.cyanAccent)),
          const SizedBox(width: 10),
          const Text("PixSpark",
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.cyanAccent)),
        ],
      ),
      actions: [
        RotationTransition(
          turns: _refreshController,
          child: IconButton(
            icon: Icon(Icons.refresh_rounded, color: textColor, size: 30),
            onPressed: _isLoading ? null : _handleRefresh,
          ),
        ),
        IconButton(
          icon: Icon(Icons.star_border_rounded, color: textColor, size: 35),
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (context) => const FavoritesScreen())),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildCategoryBar(Color textColor) {
    return SizedBox(
      height: 70,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          bool isSelected = selectedCategory == categories[index];
          return GestureDetector(
            onTap: () {
              if (selectedCategory != categories[index]) {
                setState(() {
                  selectedCategory = categories[index];
                  displayLimit = 4;
                  filteredData = [];
                });
                _fetchData();
              }
            },
            child: Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? textColor.withValues(alpha: 0.1)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(categories[index],
                        style: TextStyle(
                            color: isSelected
                                ? textColor
                                : textColor.withValues(alpha: 0.5),
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w500)),
                  ),
                  if (isSelected)
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _snakeController,
                        builder: (context, child) => CustomPaint(
                          painter: GradientSnakePainter(
                              progress: _snakeController.value),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildGrid(List<Map<String, dynamic>> data, Color cardColor) {
    final displayData = data.take(displayLimit).toList();
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 15,
          crossAxisSpacing: 15,
          childAspectRatio: 0.75),
      itemCount: displayData.length,
      itemBuilder: (context, index) {
        final item = displayData[index];
        final id = item['id'].toString();
        return _buildImageCard(item, id, favoriteIds.contains(id), cardColor);
      },
    );
  }

  Widget _buildImageCard(
      Map<String, dynamic> item, String id, bool isFav, Color cardColor) {
    return GestureDetector(
      onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (context) => DetailScreen(
                  imageUrl: item['image_url'],
                  promptText: item['prompt_text']))),
      child: Container(
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: cardColor,
            border: Border.all(color: Colors.white10)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              Positioned.fill(
                child: Hero(
                  tag: item['image_url'],
                  child: CachedNetworkImage(
                      imageUrl: item['image_url'],
                      fit: BoxFit.cover,
                      placeholder: (c, u) => Container(color: Colors.white10)),
                ),
              ),
              Positioned.fill(
                child: Container(
                    decoration: BoxDecoration(
                        gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.7)
                    ]))),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: GestureDetector(
                  onTap: () => _toggleFavorite(id),
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: const BoxDecoration(
                        color: Colors.black38, shape: BoxShape.circle),
                    child: Icon(isFav ? Icons.favorite : Icons.favorite_border,
                        color: isFav ? Colors.red : Colors.white, size: 18),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadMoreButton() {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Container(
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: const LinearGradient(
                colors: [Colors.blueAccent, Colors.cyanAccent])),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              padding:
                  const EdgeInsets.symmetric(horizontal: 50, vertical: 15)),
          onPressed: () => setState(() => displayLimit += 4),
          child: const Text("LOAD MORE",
              style:
                  TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        ),
      ),
    );
  }

  Widget _buildShimmerPlaceholder() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 15,
          crossAxisSpacing: 15,
          childAspectRatio: 0.75),
      itemCount: 4,
      itemBuilder: (context, index) => Container(
        decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  Widget _buildNoInternetUI(Color textColor, Color bgColor) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.wifi_off_rounded,
              size: 100, color: Colors.redAccent),
          const SizedBox(height: 20),
          Text("No Internet Connection",
              style: TextStyle(
                  color: textColor, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ElevatedButton(
              onPressed: _openNetworkSettings,
              child: const Text("Open Settings")),
          TextButton(
              onPressed: () => _fetchData(),
              child: const Text("Try Again",
                  style: TextStyle(color: Colors.cyanAccent))),
        ],
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    final drawerText = isDarkMode ? Colors.white : Colors.black87;
    return Drawer(
      backgroundColor: isDarkMode ? const Color(0xFF161B22) : Colors.white,
      child: Column(
        children: [
          DrawerHeader(
              child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset('assets/images/logo.png',
                  height: 70,
                  errorBuilder: (c, e, s) => const Icon(Icons.palette,
                      color: Colors.cyanAccent, size: 50)),
              Text("PixSpark",
                  style: TextStyle(
                      color: drawerText,
                      fontSize: 24,
                      fontWeight: FontWeight.bold)),
            ],
          )),
          _drawerTile(Icons.grid_view_rounded, "Home", Colors.blueAccent,
              drawerText, () => Navigator.pop(context)),
          _drawerTile(isDarkMode ? Icons.light_mode : Icons.dark_mode, "Theme",
              Colors.orange, drawerText, _toggleTheme),
          _drawerTile(
              Icons.share, "Share App", Colors.pink, drawerText, _shareApp),
          _drawerTile(Icons.privacy_tip, "Privacy Policy", Colors.green,
              drawerText, () => _launchUrl("YOUR_POLICY_URL")),
        ],
      ),
    );
  }

  Widget _drawerTile(IconData icon, String title, Color iconColor,
      Color textColor, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: iconColor, size: 30),
      title: Text(title, style: TextStyle(color: textColor, fontSize: 16)),
      onTap: onTap,
    );
  }

  void _shareApp() {
    Share.share("✨ PixSpark: Awesome AI Image Prompts! \nDownload now!");
  }
}

// --- SNAKE PAINTER ---
class GradientSnakePainter extends CustomPainter {
  final double progress;
  const GradientSnakePainter({required this.progress});
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTRB(1.5, 1.5, size.width - 1.5, size.height - 1.5);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    paint.shader = SweepGradient(colors: const [
      Colors.transparent,
      Color(0xFF00FFCC),
      Color(0xFFCC00FF),
      Colors.transparent
    ], transform: GradientRotation(progress * 2 * pi))
        .createShader(rect);
    canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(20)), paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}
