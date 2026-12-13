import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app.dart';
import 'app/router.dart';
import 'core/progress/file_store.dart';
import 'core/progress/save_service.dart';
import 'features/board/placeholder_image.dart';
import 'features/journey/level.dart';

/// The composition root: everything shared is created here and passed down
/// through constructors.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final save = await FileSaveService.load(
    DirectoryFileStore(await getApplicationSupportDirectory()),
  );
  final levels = parseLevels(await rootBundle.loadString(stage1Asset));
  runApp(
    TileToyApp(
      save: save,
      router: buildRouter(
        picture: paintPlaceholderImage(),
        save: save,
        levels: levels,
      ),
    ),
  );
}
