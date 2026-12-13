import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app.dart';
import 'app/router.dart';
import 'core/progress/file_store.dart';
import 'core/progress/save_service.dart';
import 'features/board/placeholder_image.dart';
import 'features/journey/level.dart';
import 'features/photo_import/collection.dart';
import 'features/photo_import/photo_source.dart';
import 'features/photo_import/photo_store.dart';

/// The composition root: everything shared is created here and passed down
/// through constructors.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ImagePickerPhotoSource.discardLostPhoto();
  final support = await getApplicationSupportDirectory();
  final save = await FileSaveService.load(DirectoryFileStore(support));
  final photoStore = await FilePhotoStore.open(support);
  await syncCollection(save, photoStore);
  final stages = await loadStages(rootBundle.loadString);
  runApp(
    TileToyApp(
      save: save,
      router: buildRouter(
        picture: paintPlaceholderImage(),
        save: save,
        photoStore: photoStore,
        stages: stages,
        photos: ImagePickerPhotoSource(),
      ),
    ),
  );
}
