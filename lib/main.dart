import 'package:bq_theme_shared/bq_theme_shared.dart';
import 'package:flutter/material.dart';
import 'package:telelinks/core/create.dart';
import 'package:window_manager/window_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();

  WindowOptions windowOptions = const WindowOptions(
    size: Size(750, 750),
    minimumSize: Size(600, 600),
    maximumSize: Size(900, 900),
    center: true,
    backgroundColor: Colors.transparent,
    skipTaskbar: false,
    titleBarStyle: TitleBarStyle.hidden, // Default Title Bar එක Hide කළා
  );

  windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
    await windowManager.focus();
  });

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TeleLinks',
      theme: LightTheme.lightTheme,
      darkTheme: DarkTheme.darkTheme,
      themeMode: ThemeMode.dark,
      home: const WindowWrapper(),
    );
  }
}

// 💡 Window Wrapper - Home එක ලෝඩ් වෙද්දී කලර්ස් හරියටම තියාගන්න තැන
class WindowWrapper extends StatelessWidget {
  const WindowWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 👈 ඇප් එක ඕපන් වෙද්දීම ඔයාගේ තේමාවේ නියම background color එකම මෙතනටත් දෙනවා
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: [
          const CustomTitleBar(), // Custom Title Bar එක
          // 👈 මෙතනින් තමයි Title Bar එක සහ යට පිටුව වෙන් කරන්න සිහින් රේඛාව (Divider) දාලා තියෙන්නේ
          Container(
            height: 1,
            color: Theme.of(context).dividerColor.withOpacity(
              0.4,
            ), // Theme එකේ divider color එක ලස්සනට ගැලපෙනවා
          ),
          const Expanded(
            child: CreatePage(), // ඔයාගේ මුල් පිටුව
          ),
        ],
      ),
    );
  }
}

// 🛠️ Custom Title Bar Widget
class CustomTitleBar extends StatefulWidget {
  const CustomTitleBar({super.key});

  @override
  State<CustomTitleBar> createState() => _CustomTitleBarState();
}

class _CustomTitleBarState extends State<CustomTitleBar> {
  bool _isPinned = false;

  @override
  void initState() {
    super.initState();
    _checkInitialPinnedStatus();
  }

  void _checkInitialPinnedStatus() async {
    bool pinned = await windowManager.isAlwaysOnTop();
    setState(() {
      _isPinned = pinned;
    });
  }

  // Global Theme එකෙන් නිදහස්, සම්පූර්ණයෙන්ම Transparent බටන් එකක් හදන Helper Method එක
  Widget _buildWindowButton({
    required Widget icon,
    required VoidCallback onPressed,
    Color? hoverColor,
    String? tooltip,
    double width = 45,
  }) {
    return SizedBox(
      width: width,
      height: 36,
      child: Tooltip(
        message: tooltip ?? '',
        child: InkWell(
          onTap: onPressed,
          hoverColor: hoverColor ?? Colors.white.withOpacity(0.08),
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          child: Center(child: icon),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      color: Theme.of(
        context,
      ).scaffoldBackgroundColor, // Background එක මුල් පිටුවේ පාටටම සමානයි
      child: Row(
        children: [
          // වම් පැත්තේ Drag කරන්න පුළුවන් Area එක
          Expanded(
            child: DragToMoveArea(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.centerLeft,
                child: Text(
                  'TeleLinks',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ),

          // දකුණු පැත්තේ තියෙන පිරිසිදු, Transparent Window Controls
          Row(
            children: [
              // 📌 Pin (Always on Top) Button
              _buildWindowButton(
                tooltip: _isPinned
                    ? 'Unpin Window'
                    : 'Pin Window (Always on Top)',
                icon: Icon(
                  _isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                  size: 15,
                  color: _isPinned
                      ? Theme.of(context).primaryColor
                      : Colors.white70,
                ),
                onPressed: () async {
                  setState(() {
                    _isPinned = !_isPinned;
                  });
                  await windowManager.setAlwaysOnTop(_isPinned);
                },
              ),

              // ➖ Minimize Button
              _buildWindowButton(
                tooltip: 'Minimize',
                icon: const Icon(
                  Icons.minimize,
                  size: 15,
                  color: Colors.white70,
                ),
                onPressed: () async {
                  await windowManager.minimize();
                },
              ),

              // 🔲 Maximize / Restore Button
              _buildWindowButton(
                tooltip: 'Maximize',
                icon: const Icon(
                  Icons.crop_square,
                  size: 15,
                  color: Colors.white70,
                ),
                onPressed: () async {
                  bool isMaximized = await windowManager.isMaximized();
                  if (isMaximized) {
                    await windowManager.unmaximize();
                  } else {
                    await windowManager.maximize();
                  }
                },
              ),

              // ❌ Close Button
              _buildWindowButton(
                tooltip: 'Close',
                width: 48,
                hoverColor: Colors.red.withOpacity(
                  0.85,
                ), // මවුස් එක උඩට ආවම විතරක් රතු වෙන්න
                icon: const Icon(Icons.close, size: 15, color: Colors.white70),
                onPressed: () async {
                  await windowManager.close();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
