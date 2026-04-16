$adb = "C:\Users\rahul\AppData\Local\Android\Sdk\platform-tools\adb.exe"
$apk = "D:\Apps\CurrentlyWorking\Habit Tracker Claude\build\app\outputs\flutter-apk\app-debug.apk"
$device = "RZCW12F67GB"

& $adb -s $device install -r $apk
