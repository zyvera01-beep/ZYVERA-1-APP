import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';

class DetailScreen extends StatefulWidget {
  final String imageUrl;
  final String promptText;

  const DetailScreen({
    super.key,
    required this.imageUrl,
    required this.promptText,
  });

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  bool isGenerating = false;
  bool showPromptBox = false;
  double progressValue = 0.0;
  String displayedText = "";
  int _charIndex = 0;
  bool isDarkMode = true;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      isDarkMode = prefs.getBool('isDarkMode') ?? true;
    });
  }

  void _sharePrompt() {
    final String shareContent =
        "Check out this amazing AI Prompt from PixSpark! ✨\n\n"
        "Prompt: ${widget.promptText}\n\n"
        "Image Reference: ${widget.imageUrl}";

    Share.share(shareContent);
  }

  Future<void> _launchGemini() async {
    final Uri url = Uri.parse('https://gemini.google.com/');
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Could not launch Gemini")),
      );
    }
  }

  void startGeneration() {
    setState(() {
      isGenerating = true;
      progressValue = 0.0;
      showPromptBox = false;
      displayedText = "";
      _charIndex = 0;
    });

    Timer.periodic(const Duration(milliseconds: 40), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (progressValue < 1.0) {
          progressValue += 0.02;
        } else {
          timer.cancel();
          isGenerating = false;
          showPromptBox = true;
          startTypewriter();
        }
      });
    });
  }

  void startTypewriter() {
    Timer.periodic(const Duration(milliseconds: 20), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_charIndex < widget.promptText.length) {
        setState(() {
          displayedText += widget.promptText[_charIndex];
          _charIndex++;
        });
      } else {
        timer.cancel();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = isDarkMode ? const Color(0xFF0D1117) : Colors.white;
    final textColor = isDarkMode ? Colors.white : Colors.black87;
    final boxColor =
        isDarkMode ? const Color(0xFF161B22) : const Color(0xFFF7FAFC);

    final iconColor = isDarkMode ? Colors.white : Colors.black87;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: iconColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("PixSpark",
            style: TextStyle(color: iconColor, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SizedBox(
        width: double.infinity,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.50,
                  ),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        // FIXED: withOpacity replaced with withValues
                        color: Colors.black
                            .withValues(alpha: isDarkMode ? 0.5 : 0.1),
                        blurRadius: 20,
                        spreadRadius: 2,
                      )
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.network(
                      widget.imageUrl,
                      fit: BoxFit.contain,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return const Center(
                            child: CircularProgressIndicator(
                                color: Color(0xFF6A5AE0)));
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                if (!isGenerating && !showPromptBox)
                  _buildLargeButton("Generate AI Prompt", Icons.auto_awesome,
                      startGeneration),
                if (isGenerating) _buildProgressSection(textColor),
                if (showPromptBox) ...[
                  _buildPromptBox(boxColor, textColor),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: _buildSmallButton("Copy", Icons.copy_all, () {
                          Clipboard.setData(
                              ClipboardData(text: widget.promptText));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text("Copied to Clipboard!"),
                                backgroundColor: Color(0xFF6A5AE0)),
                          );
                        }),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildSmallButton(
                            "Share", Icons.share, _sharePrompt),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  _buildLargeButton(
                      "Open Gemini", Icons.rocket_launch, _launchGemini),
                ],
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPromptBox(Color boxColor, Color textColor) {
    // FIXED: withOpacity replaced with withValues
    final borderColor = isDarkMode
        ? Colors.blueAccent.withValues(alpha: 0.4)
        : Colors.blueAccent.withValues(alpha: 0.8);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 5, bottom: 8),
          child: Text("Generated Prompt:",
              style: TextStyle(
                  // FIXED: withOpacity replaced with withValues
                  color: textColor.withValues(alpha: 0.7),
                  fontWeight: FontWeight.bold,
                  fontSize: 14)),
        ),
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxHeight: 180),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: boxColor,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: borderColor, width: 2.0),
          ),
          child: RawScrollbar(
            // FIXED: withOpacity replaced with withValues
            thumbColor: Colors.blueAccent.withValues(alpha: 0.5),
            radius: const Radius.circular(10),
            thickness: 4,
            thumbVisibility: true,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Text(
                  displayedText.isEmpty ? widget.promptText : displayedText,
                  style: TextStyle(
                      color: textColor,
                      fontSize: 15,
                      height: 1.6,
                      letterSpacing: 0.3),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProgressSection(Color textColor) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              height: 100,
              width: 100,
              child: CircularProgressIndicator(
                value: progressValue,
                strokeWidth: 8,
                backgroundColor: isDarkMode ? Colors.white10 : Colors.black12,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(Color(0xFF6A5AE0)),
              ),
            ),
            Text("${(progressValue * 100).toInt()}%",
                style: TextStyle(
                    color: textColor,
                    fontSize: 20,
                    fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 20),
        Text("Creating Magic...",
            style: TextStyle(
                fontWeight: FontWeight.w600,
                color:
                    isDarkMode ? Colors.cyanAccent : const Color(0xFF6A5AE0))),
      ],
    );
  }

  Widget _buildLargeButton(String label, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 60,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          gradient: const LinearGradient(
              colors: [Color(0xFF6A5AE0), Color(0xFF42A5F5)]),
          boxShadow: [
            BoxShadow(
                // FIXED: withOpacity replaced with withValues
                color: const Color(0xFF6A5AE0).withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(0, 5))
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 22),
            const SizedBox(width: 12),
            Text(label,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildSmallButton(String label, IconData icon, VoidCallback onTap) {
    // FIXED: withOpacity replaced with withValues
    final dynamicBorderColor = isDarkMode
        ? Colors.blueAccent.withValues(alpha: 0.5)
        : Colors.blue.shade700;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: isDarkMode
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.blue.shade50,
          border: Border.all(color: dynamicBorderColor, width: 2.0),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                color: isDarkMode ? Colors.blueAccent : Colors.blue.shade700,
                size: 20),
            const SizedBox(width: 8),
            Text(label,
                style: TextStyle(
                    color: isDarkMode ? Colors.white : Colors.blue.shade900,
                    fontSize: 15,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
