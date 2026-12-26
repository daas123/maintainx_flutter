import 'package:flutter/material.dart';

/// Disposes ephemeral route resources (e.g. [TextEditingController]s) only
/// when the wrapped modal widget tree unmounts after its exit animation
/// completes, avoiding premature disposal during transition frames.
class AutoDisposeScope extends StatefulWidget {
  final List<ChangeNotifier> resources;
  final Widget child;

  const AutoDisposeScope({
    super.key,
    required this.resources,
    required this.child,
  });

  @override
  State<AutoDisposeScope> createState() => _AutoDisposeScopeState();
}

class _AutoDisposeScopeState extends State<AutoDisposeScope> {
  @override
  void dispose() {
    for (final resource in widget.resources) {
      resource.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
