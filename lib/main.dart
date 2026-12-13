import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/router.dart';
import 'features/board/placeholder_image.dart';

/// The composition root: everything shared is created here and passed down
/// through constructors.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(TileToyApp(router: buildRouter(picture: paintPlaceholderImage())));
}
