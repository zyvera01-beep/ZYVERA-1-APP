import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'detail_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> favoriteList = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFavoritesFromDb();
  }

  // Database se favorites fetch karne ka method
  Future<void> _loadFavoritesFromDb() async {
    setState(() => isLoading = true);

    final prefs = await SharedPreferences.getInstance();
    List<String> favIds = prefs.getStringList('my_favorites') ?? [];

    if (favIds.isEmpty) {
      setState(() {
        favoriteList = [];
        isLoading = false;
      });
      return;
    }

    try {
      final response = await supabase
          .from('prompts')
          .select()
          .inFilter('id', favIds.map((e) => int.parse(e)).toList());

      setState(() {
        favoriteList = List<Map<String, dynamic>>.from(response);
        isLoading = false;
      });
    } catch (e) {
      debugPrint("Error: $e");
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Dark Background Color
    const bgColor = Color(0xFF0D1117);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: const Text(
          "My Favorites ❤️",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.cyanAccent),
            )
          : favoriteList.isEmpty
              ? _buildEmptyState()
              : _buildGrid(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // FIXED: withValues used for opacity
          Icon(
            Icons.favorite_border,
            size: 80,
            color: Colors.white.withValues(alpha: 0.1),
          ),
          const SizedBox(height: 10),
          const Text(
            "No favorites found!",
            style: TextStyle(color: Colors.white54),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(15),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 15,
        crossAxisSpacing: 15,
        childAspectRatio: 0.75,
      ),
      itemCount: favoriteList.length,
      itemBuilder: (context, index) {
        final item = favoriteList[index];
        return GestureDetector(
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => DetailScreen(
                  imageUrl: item['image_url'],
                  promptText: item['prompt_text'],
                ),
              ),
            );
            // Refresh logic if user un-favorites something
            _loadFavoritesFromDb();
          },
          child: Hero(
            tag: item['image_url'],
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: CachedNetworkImage(
                imageUrl: item['image_url'],
                fit: BoxFit.cover,
                // FIXED: Using const for placeholder container
                placeholder: (context, url) => Container(
                  color: Colors.white.withValues(alpha: 0.05),
                ),
                errorWidget: (context, url, error) => const Icon(
                  Icons.broken_image,
                  color: Colors.white24,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
