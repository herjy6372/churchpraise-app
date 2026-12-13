# Google Mobile Ads가 쓰는 WorkManager의 Room DB는 리플렉션으로 생성된다.
# R8이 WorkDatabase_Impl을 지우면 출시 빌드가 시작하자마자 종료된다 (1.7.0 빌드 24).
-keep class * extends androidx.room.RoomDatabase { <init>(); }
