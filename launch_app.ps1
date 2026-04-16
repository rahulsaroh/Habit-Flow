$adb = "C:\Users\rahul\AppData\Local\Android\Sdk\platform-tools\adb.exe"
$device = "adb-RZCW12F67GB-bKNDsY (2)._adb-tls-connect._tcp"

& $adb -s $device shell am start -n com.habitflow.habit_flow/.MainActivity
