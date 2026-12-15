import '../../l10n/app_localizations.dart';
import '../daily/daily_image.dart';

enum AlbumId { animals, food, landscapes, festivals, cities, daily }

/// A themed set of pictures the Toy Box collects.
class Album {
  const Album(this.id, this.imageIds);

  final AlbumId id;
  final List<String> imageIds;
}

/// The album named [name], an [AlbumId.name], or null.
Album? albumByName(String name) =>
    albums.where((album) => album.id.name == name).firstOrNull;

String _id(String pool, int number) =>
    '${pool}_${number.toString().padLeft(2, '0')}';

/// The five Journey albums hold 8 pictures each, in order; the Daily album
/// holds the whole Daily pool.
final albums = [
  for (final (i, id) in AlbumId.values.take(5).indexed)
    Album(id, [for (var n = 1; n <= 8; n++) _id('journey', i * 8 + n)]),
  Album(AlbumId.daily, [
    for (var n = 1; n <= dailyPoolSize; n++) _id('daily', n),
  ]),
];

String albumName(AppLocalizations l10n, AlbumId id) => switch (id) {
  AlbumId.animals => l10n.albumAnimals,
  AlbumId.food => l10n.albumFood,
  AlbumId.landscapes => l10n.albumLandscapes,
  AlbumId.festivals => l10n.albumFestivals,
  AlbumId.cities => l10n.albumCities,
  AlbumId.daily => l10n.albumDaily,
};
