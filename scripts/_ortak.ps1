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

function Get-WebPort {
    $port = "8000"
    if (Test-Path ".env") {
        $line = Select-String -Path ".env" -Pattern "^\s*WEB_PORT\s*=\s*(\d+)" | Select-Object -First 1
        if ($line) { $port = $line.Matches[0].Groups[1].Value }
    }
    return $port
}
