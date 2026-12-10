import 'package:flutter/material.dart';
import '../core/controller.dart';
import 'auth.dart';
import 'shell.dart';

/// Remember guest choice without changing or importing the guest workspace.
class AccountEntry extends StatelessWidget {
  final AppController app;
  const AccountEntry({super.key, required this.app});
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: app,
    builder: (context, _) => app.guest && !app.welcomeDismissed
        ? LoginPage(app: app, onContinueGuest: app.dismissWelcome)
        : const AtelierShell(),
  );
}
