import '../../core/progress/save_service.dart';
import '../daily/daily_image.dart';
import '../journey/level.dart';

/// The ids of the Journey and Daily images the player has solved: an image
/// of a Level with a star, or of a Daily Puzzle solved on its date.
Set<String> solvedImageIds(List<Stage> stages, SaveService save) => {
  for (final stage in stages)
    for (final level in stage.levels)
      if (save.levelRecord(level.id) != null) level.imageId,
  for (final date in save.solvedDates) dailyImageId(date),
};
