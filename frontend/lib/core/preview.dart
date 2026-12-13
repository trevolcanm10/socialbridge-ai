import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

class Preview extends StatelessWidget {
  const Preview({
    super.key,
    required this.title,
    required this.color,
    required this.icon,
    required this.message,
    this.path,
  });
  final String title;
  final Color color;
  final IconData icon;
  final String message;
  final String? path;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Card(
      color: color,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: path == null ? null : () => context.go(path!),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 30),
                  const Spacer(),
                  if (path != null) const Icon(Icons.arrow_forward),
                ],
              ),
              const SizedBox(height: 18),
              Text(title, style: theme.titleLarge),
              const SizedBox(height: 6),
              Text(message, style: theme.bodyLarge),
            ],
          ),
        ),
      ),
    );
  }
}

class FeaturePage extends StatelessWidget {
  const FeaturePage({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(context).textTheme.displayMedium,
            ),
          ),
        ),
        ...children,
        const Padding(
          padding: EdgeInsets.all(14),
          child: Text('SocialBridge AI is not a medical diagnostic tool.'),
        ),
      ],
    ),
  );
}
