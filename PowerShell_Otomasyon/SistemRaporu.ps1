$os = Get-CimInstance -ClassName Win32_OperatingSystem
$toplamRamGB = [math]::Round($os.TotalVisibleMemorySize / 1MB, 2)
$bosRamGB    = [math]::Round($os.FreePhysicalMemory / 1MB, 2)
$kullanilanRamGB = [math]::Round($toplamRamGB - $bosRamGB, 2)
$ramYuzde    = [math]::Round(($kullanilanRamGB / $toplamRamGB) * 100, 1)

$cpu = Get-CimInstance -ClassName Win32_Processor
$diskler = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DriveType=3"

$sistemOzeti = [PSCustomObject]@{
    "Bilgisayar Adı"      = $env:COMPUTERNAME
    "İşletim Sistemi"     = $os.Caption
    "Son Açılış Zamanı"   = $os.LastBootUpTime.ToString("dd.MM.yyyy HH:mm")
    "İşlemci Modeli"      = $cpu.Name.Trim()
    "Fiziksel Çekirdek"   = $cpu.NumberOfCores
    "Anlık CPU Yükü (%)"  = "% $($cpu.LoadPercentage)"
    "RAM Durumu (GB)"     = "$kullanilanRamGB GB / $toplamRamGB GB (% $ramYuzde)"
}

$diskRaporu = foreach ($disk in $diskler) {
    $toplamDisk = [math]::Round($disk.Size / 1GB, 2)
    $bosDisk    = [math]::Round($disk.FreeSpace / 1GB, 2)
    $doluluk    = [math]::Round((($toplamDisk - $bosDisk) / $toplamDisk) * 100, 1)

    [PSCustomObject]@{
        "Sürücü"           = $disk.DeviceID
        "Toplam Alan (GB)" = "$toplamDisk GB"
        "Boş Alan (GB)"    = "$bosDisk GB"
        "Doluluk Oranı"    = "% $doluluk"
    }
}

$tarihDamgasi = Get-Date -Format "yyyyMMdd_HHmm"
$raporYolu    = "C:\PowerShell_Otomasyon\SistemRaporu_$tarihDamgasi.html"
$olusturmaZamani = Get-Date -Format "dd.MM.yyyy HH:mm:ss"

$css = @"
<style>
    body { font-family: 'Segoe UI', Tahoma, sans-serif; background-color: #f4f6f9; color: #333; margin: 30px; }
    h1 { color: #1e293b; border-bottom: 2px solid #3b82f6; padding-bottom: 8px; }
    h2 { color: #334155; margin-top: 25px; }
    table { border-collapse: collapse; width: 100%; background: #fff; box-shadow: 0 1px 3px rgba(0,0,0,0.1); }
    th, td { border: 1px solid #cbd5e1; padding: 10px 14px; text-align: left; }
    th { background-color: #1e293b; color: #ffffff; }
    tr:nth-child(even) { background-color: #f8fafc; }
    .meta { color: #64748b; font-size: 0.9em; margin-bottom: 20px; }
</style>
"@

$ozetHtml = $sistemOzeti | ConvertTo-Html -Fragment -As List
$diskHtml = $diskRaporu  | ConvertTo-Html -Fragment

$tamHtml = ConvertTo-Html -Head $css -Body @"
    <h1>Otomatik Sistem Kaynak Raporu</h1>
    <p class="meta">Rapor Oluşturma Zamanı: <strong>$olusturmaZamani</strong></p>
    <h2>1. Donanım ve İşletim Sistemi Özeti</h2>
    $ozetHtml
    <h2>2. Yerel Disk Kapasite Durumu</h2>
    $diskHtml
"@

$tamHtml | Out-File -FilePath $raporYolu -Encoding UTF8
Write-Host "Rapor başarıyla oluşturuldu: $raporYolu" -ForegroundColor Green
