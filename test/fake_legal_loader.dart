import 'package:tile_toy/features/legal/legal_loader.dart';

import 'fake_file_store.dart';

/// Shows the copies built into the app, as when offline.
LegalLoader offlineLegalLoader() =>
    LegalLoader(cache: FakeFileStore(), fetch: (_, _) async => null);
