/// mcf_ui — shared design tokens and reusable components.
///
/// Deliberately dependency-light (Flutter SDK only) so it can be extracted
/// or deleted without touching platform plugins. See README "package choices".
///
/// This barrel file is the package's public API: the app imports only
/// `package:mcf_ui/mcf_ui.dart`, never files deep inside src/.
library;

// Components — buttons, displays and inputs.
export 'src/components/amount_display.dart';
export 'src/components/buttons.dart';
export 'src/components/camera_frame.dart';
export 'src/components/card_tile.dart';
export 'src/components/code_input.dart';
export 'src/components/list_row.dart';
export 'src/components/segmented_control.dart';
export 'src/components/skeleton.dart';
export 'src/components/status_chip.dart';
export 'src/components/step_indicator.dart';

// Theme + the semantic design tokens everything is built from.
export 'src/theme.dart';
export 'src/tokens.dart';