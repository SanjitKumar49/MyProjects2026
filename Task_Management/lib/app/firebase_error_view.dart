import 'package:flutter/material.dart';

class FirebaseErrorView extends StatelessWidget {
  const FirebaseErrorView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_rounded,
                size: 54,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Firebase could not start',
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text(
                'Make sure google-services.json (Android) and '
                'GoogleService-Info.plist (iOS) are present and match the '
                'application id, then restart the app.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please fully restart the application.'),
                    ),
                  );
                },
                icon: const Icon(Icons.info_outline_rounded),
                label: const Text('How do I fix this?'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
