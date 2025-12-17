# Geo Alarm - Audio Setup Helper
# This script helps you quickly set up an alarm sound

Write-Host "🎵 Geo Alarm - Audio Setup Helper" -ForegroundColor Cyan
Write-Host "=================================" -ForegroundColor Cyan
Write-Host ""

$assetsFolder = "assets"
$soundFile = "$assetsFolder\alarm_sound.mp3"

# Check if assets folder exists
if (-not (Test-Path $assetsFolder)) {
    Write-Host "❌ Assets folder not found!" -ForegroundColor Red
    Write-Host "Make sure you're running this from the project root directory." -ForegroundColor Yellow
    exit 1
}

Write-Host "Current alarm sound status:" -ForegroundColor Yellow
if (Test-Path $soundFile) {
    $fileSize = (Get-Item $soundFile).Length
    if ($fileSize -lt 1000) {
        Write-Host "⚠️  Placeholder file detected ($fileSize bytes)" -ForegroundColor Yellow
        Write-Host "   You need to replace this with a real MP3 file." -ForegroundColor Yellow
    } else {
        Write-Host "✅ Valid alarm sound detected ($([math]::Round($fileSize/1024, 2)) KB)" -ForegroundColor Green
        Write-Host ""
        Write-Host "Your alarm sound is ready! You can run the app now." -ForegroundColor Green
        exit 0
    }
} else {
    Write-Host "❌ No alarm sound file found!" -ForegroundColor Red
}

Write-Host ""
Write-Host "📥 How to add an alarm sound:" -ForegroundColor Cyan
Write-Host "   1. Download a free MP3 alarm sound from one of these sites:" -ForegroundColor White
Write-Host "      • https://freesound.org/ (search for 'alarm')" -ForegroundColor Gray
Write-Host "      • https://mixkit.co/free-sound-effects/alarm/" -ForegroundColor Gray
Write-Host "      • https://www.zapsplat.com/ (search for 'alarm')" -ForegroundColor Gray
Write-Host ""
Write-Host "   2. Copy the downloaded MP3 file to:" -ForegroundColor White
Write-Host "      $((Get-Location).Path)\assets\alarm_sound.mp3" -ForegroundColor Gray
Write-Host ""
Write-Host "   3. Run this script again to verify, or just run:" -ForegroundColor White
Write-Host "      flutter run" -ForegroundColor Gray
Write-Host ""

# Offer to open browser
$openBrowser = Read-Host "Would you like to open freesound.org in your browser? (Y/N)"
if ($openBrowser -eq 'Y' -or $openBrowser -eq 'y') {
    Write-Host "🌐 Opening browser..." -ForegroundColor Cyan
    Start-Process "https://freesound.org/search/?q=alarm&f=&s=score+desc&advanced=0&g=1"
    Write-Host ""
    Write-Host "✅ Browser opened! Download an alarm sound and save it as:" -ForegroundColor Green
    Write-Host "   $soundFile" -ForegroundColor Gray
}

Write-Host ""
Write-Host "💡 Tip: Look for short alarm sounds (3-10 seconds) for best results!" -ForegroundColor Yellow
Write-Host ""
