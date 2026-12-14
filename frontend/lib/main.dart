import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'core/navigation/app_router.dart';
import 'core/network/api_client.dart';
import 'core/theme/theme.dart';
import 'features/identity/session.dart';

void main() {
  usePathUrlStrategy();
  runApp(const SocialBridgeApp());
}

class SocialBridgeApp extends StatefulWidget {
  const SocialBridgeApp({super.key, this.client});
  final APIClient? client;

  @override
  State<SocialBridgeApp> createState() => _SocialBridgeAppState();
}

class _SocialBridgeAppState extends State<SocialBridgeApp> {
  late final client = widget.client ?? APIClient();
  late final session = Session(client);
  late final router = createRouter(session);
  late final AppLifecycleListener lifecycle;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onResume: session.checkExpiry);
  }

  @override
  void dispose() {
    lifecycle.dispose();
    router.dispose();
    session.dispose();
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
