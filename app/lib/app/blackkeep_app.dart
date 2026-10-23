import 'package:flutter/material.dart';

import '../ui/team_setup_screen.dart';
import 'blackkeep_theme.dart';

class BlackkeepApp extends StatelessWidget {
  const BlackkeepApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'The Last Bell of Blackkeep',
      debugShowCheckedModeBanner: false,
      theme: BlackkeepTheme.data,
      home: const TeamSetupScreen(),
    );
  }
}
