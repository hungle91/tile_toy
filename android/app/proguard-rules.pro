# play-services-ads pulls WorkManager 2.7 / Room 2.2.5, whose keep rule omits the
# no-arg constructor Room calls by reflection; R8 full mode strips it and the app
# crashes at startup ("Failed to create an instance of androidx.work.impl.WorkDatabase").
-keep class * extends androidx.room.RoomDatabase { <init>(); }
