import 'package:flutter/material.dart';
import 'core/navigation/app_router.dart';
import 'core/network/api_client.dart';
import 'core/theme/theme.dart';

void main() => runApp(const SocialBridgeApp());

class SocialBridgeApp extends StatefulWidget {
  const SocialBridgeApp({super.key, this.client});
  final APIClient? client;

  @override
  State<SocialBridgeApp> createState() => _SocialBridgeAppState();
}

class _SocialBridgeAppState extends State<SocialBridgeApp> {
  late final client = widget.client ?? APIClient();
  late final router = createRouter(client);

  @override
  void dispose() {
    router.dispose();
    if (widget.client == null) client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'SocialBridge AI',
    debugShowCheckedModeBanner: false,
    theme: lightTheme,
    routerConfig: router,
  );
}
