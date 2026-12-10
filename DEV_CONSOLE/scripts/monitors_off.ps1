# T192/T193: гашение ЭКРАНОВ (спящий режим) — адресная посылка SC_MONITORPOWER=2
# в окно рабочего стола (Progman) ×3 с паузой 700мс + дубль в WorkerW.
# HWND_BROADCAST деградирует на машинах с зависшими окнами (возвращает успех,
# импульс не доходит); адресная посылка в шелл-окно минует всех.
# Зовётся эндпоинтом /monitors-off через: powershell -NoProfile -ExecutionPolicy Bypass -File <сей файл>
Add-Type -MemberDefinition @'
[DllImport("user32.dll")] public static extern IntPtr FindWindow(string cls, string title);
[DllImport("user32.dll")] public static extern IntPtr SendMessageTimeout(IntPtr h, uint m, IntPtr w, IntPtr l, uint f, uint t, out IntPtr r);
'@ -Name W2 -Namespace M2

$r = [IntPtr]::Zero
$pm = [M2.W2]::FindWindow('Progman', $null)
for ($i = 1; $i -le 3; $i++) {
  [M2.W2]::SendMessageTimeout($pm, 0x0112, [IntPtr]0xF170, [IntPtr]2, 2, 5000, [ref]$r) | Out-Null
  Start-Sleep -Milliseconds 700
}
$ww = [M2.W2]::FindWindow('WorkerW', $null)
if ($ww -ne [IntPtr]::Zero) {
  [M2.W2]::SendMessageTimeout($ww, 0x0112, [IntPtr]0xF170, [IntPtr]2, 2, 5000, [ref]$r) | Out-Null
}
