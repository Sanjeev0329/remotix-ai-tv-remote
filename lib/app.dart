import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'providers/tv_remote_provider.dart';
import 'ui/screens/tv_list_screen.dart';

/// Root widget: theme and providers.
class SamsungTvRemoteApp extends StatelessWidget {
  const SamsungTvRemoteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => TvRemoteProvider(),
      child: MaterialApp(
        title: 'Samsung TV Remote',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        home: const TvListScreen(),
      ),
    );
  }
}
