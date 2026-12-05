import 'package:jaspr/jaspr.dart';

/// Alias for Jaspr's [Component] so UI trees read like Flutter.
typedef Widget = Component;

/// Flutter-named wrapper around Jaspr's [StatelessComponent].
abstract class StatelessWidget extends StatelessComponent {
  const StatelessWidget({super.key});
}

/// Flutter-named wrapper around Jaspr's [StatefulComponent].
abstract class StatefulWidget extends StatefulComponent {
  const StatefulWidget({super.key});
}
