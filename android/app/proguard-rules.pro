# WorkManager يعتمد على Room، و Room يجد صنف قاعدة البيانات المولَّد (WorkDatabase_Impl) بالاسم وقت التشغيل.
# مع AGP 9 يحسّن R8 هذا الكود بشكل يكسر بناء الاسم فيتعطل التطبيق عند الفتح:
#   "Failed to create an instance of class androidx.work.impl.WorkDatabase..."
# نُبقي مكتبات Room و WorkManager كما هي دون تحسين أو إعادة تسمية.
-keep class androidx.room.** { *; }
-keep class androidx.work.** { *; }
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class * extends androidx.work.ListenableWorker {
    public <init>(android.content.Context, androidx.work.WorkerParameters);
}
