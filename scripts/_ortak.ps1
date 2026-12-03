# kur.ps1 ve tasimaya-hazirla.ps1 tarafindan kullanilan ortak fonksiyonlar.

function Write-Step($msg) { Write-Host ""; Write-Host "==> $msg" -ForegroundColor Cyan }

function Stop-WithError($msg) {
    Write-Host ""
    Write-Host "HATA: $msg" -ForegroundColor Red
    exit 1
}

function Test-DockerReady {
    docker info *> $null
    return ($LASTEXITCODE -eq 0)
}

# Docker calismiyorsa Docker Desktop'i baslatir ve hazir olmasini bekler.
function Initialize-Docker {
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
        Stop-WithError "Docker bulunamadi. Once Docker Desktop kurun: https://www.docker.com/products/docker-desktop/"
    }
    if (Test-DockerReady) { return }

    $exe = Join-Path $env:ProgramFiles "Docker\Docker\Docker Desktop.exe"
    if (Test-Path $exe) {
        Write-Step "Docker Desktop baslatiliyor..."
        Start-Process $exe
    } else {
        Write-Host "Docker Desktop'i elle baslatin, bekleniyor..."
    }
    for ($i = 0; $i -lt 90; $i++) {
        if (Test-DockerReady) { Write-Host "Docker hazir."; return }
        Start-Sleep -Seconds 2
    }
    Stop-WithError "Docker 3 dakika icinde hazir olmadi. Docker Desktop'i acip tekrar deneyin."
}

# Bir servisin healthcheck'i 'healthy' olana kadar bekler.
function Wait-ServiceHealthy($service, $timeoutSec = 120) {
    for ($i = 0; $i -lt $timeoutSec; $i += 2) {
        $id = docker compose ps -q $service 2>$null
        if ($id) {
            $state = docker inspect -f "{{.State.Health.Status}}" $id 2>$null
            if ($state -eq "healthy") { return }
        }
        Start-Sleep -Seconds 2
    }
    Stop-WithError "'$service' servisi $timeoutSec saniyede hazir olmadi. Kontrol: docker compose logs $service"
}

# Ayni compose proje adiyla BASKA bir klasorden kurulmus bir sistem varsa durur.
# (Ornek: ayni bilgisayarda D:\...\MacSogutma kuruluyken E:\...\MacSogutma kopyasini calistirmak.
#  Ikisi ayni container ve veritabanini kullanir; birbirini bozar.)
function Assert-NoOtherInstall {
    $cfgJson = docker compose config --format json 2>$null
    if ($LASTEXITCODE -ne 0 -or -not $cfgJson) { Stop-WithError "docker-compose.yml okunamadi." }
    $project = ($cfgJson | Out-String | ConvertFrom-Json).name
    $here = (Resolve-Path "docker-compose.yml").Path

    $ids = docker ps -a -q --filter "label=com.docker.compose.project=$project" 2>$null
    if (-not $ids) { $script:OwnInstallExists = $false; return }

    # Not: 'docker inspect -f' sablonu PowerShell 5.1'de tirnak bozulmasi yuzunden calismaz; JSON okunur.
    $info = docker inspect $ids 2>$null | Out-String | ConvertFrom-Json
    $hereDir = (Split-Path $here -Parent).TrimEnd('\','/')
    $others = @()
    foreach ($c in @($info)) {
        $dir = $null
        if ($c -and $c.Config -and $c.Config.Labels) {
            $dir = $c.Config.Labels.'com.docker.compose.project.working_dir'
        }
        # Guvenli taraf: klasor okunamazsa da baska kurulum varsay.
        if (-not $dir) { $dir = "(bilinmeyen klasor - container: $($c.Name))" }
        if ($dir.TrimEnd('\','/') -ine $hereDir) { $others += $dir }
    }
    $others = @($others | Sort-Object -Unique)

    if ($others.Count -gt 0) {
        Write-Host ""
        Write-Host "DURDURULDU: Bu bilgisayarda '$project' adli kurulum zaten var:" -ForegroundColor Red
        $others | ForEach-Object { Write-Host "    $_" -ForegroundColor Yellow }
        Write-Host "Bu klasor ($hereDir) calistirilirsa ayni container ve veritabanini kullanir," -ForegroundColor Red
        Write-Host "iki kurulum birbirine karisir. Hicbir degisiklik yapilmadi." -ForegroundColor Red
        Write-Host ""
        Write-Host "Secenekler:"
        Write-Host "  1) Mevcut kurulumu kullanin: o klasordeki kur.bat'i calistirin."
        Write-Host "  2) Ikisini AYRI calistirmak icin bu klasordeki .env dosyasina ekleyin:"
        Write-Host "       COMPOSE_PROJECT_NAME=${project}_2"
        Write-Host "       WEB_PORT=8001"
        Write-Host "  3) Kurulumu bilerek bu klasore TASIDIYSANIZ (eski klasor artik kullanilmayacaksa)"
        Write-Host "     eski container'lari kaldirin (veritabani KORUNUR), sonra tekrar calistirin:"
        Write-Host "       docker compose -p $project down"
        exit 1
    }
    $script:OwnInstallExists = $true
}

# Web portu baska bir program tarafindan kullaniliyorsa durur.
# Bu klasorun kendi kurulumu zaten varsa (port onun olabilir) kontrol atlanir.
function Assert-WebPortFree {
    if ($script:OwnInstallExists) { return }
    $port = [int](Get-WebPort)
    $busy = Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue
    if ($busy) {
        $proc = (Get-Process -Id ($busy | Select-Object -First 1).OwningProcess -ErrorAction SilentlyContinue).ProcessName
        Write-Host ""
        Write-Host "DURDURULDU: $port portu baska bir program tarafindan kullaniliyor ($proc)." -ForegroundColor Red
        Write-Host "Bu klasordeki .env dosyasina bos bir port yazin, ornek:  WEB_PORT=8001"
        exit 1
    }
}

function Get-WebPort {
    $port = "8000"
    if (Test-Path ".env") {
        $line = Select-String -Path ".env" -Pattern "^\s*WEB_PORT\s*=\s*(\d+)" | Select-Object -First 1
        if ($line) { $port = $line.Matches[0].Groups[1].Value }
    }
    return $port
}
