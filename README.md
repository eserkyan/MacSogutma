# HVAC Test System Skeleton

Bu proje, Django + PostgreSQL + Redis + Celery + Docker tabanli HVAC test otomasyonu icin moduler bir baslangic iskeleti sunar.

## Moduller

- `core`: ortak enum, yardimci model, ayarlar ekrani, cleanup task
- `companies`: firma yonetimi
- `products`: urun/model yonetimi
- `recipes`: faz sureleri ve limit yapisi
- `plc`: Modbus istemcisi, parser, poller, time sync, PLC event log
- `tests`: test kaydi, sample, evaluation, state machine, orchestration
- `reports`: PDF ve Excel rapor uretimi
- `dashboard`: operasyon ana ekrani

## One Cikan Mimari Kararlar

- Monitoring ve test execution birbirinden ayridir.
- Idle durumdaki canli veri DB sample tablosuna yazilmaz; yalnizca aktif test varsa `TestSample` olusur.
- Evaluation varsayilan olarak ilgili fazdaki gecerli sample ortalamalari uzerinden yapilir.
- Tag validity bilgisi sample bazli kullanilir; genel tekil `DataValid` alani yoktur.
- Recipe canli referans olarak degil, snapshot olarak test kaydina kopyalanir.
- PLC tarafina sadece ust seviye komutlar yazilir.
- Raporlar PDF ve Excel olarak host makinede saklanir.

## En Kolay Yol: Klasoru Kopyala (Git gerekmez)

Tek gereksinim **Docker Desktop**'tir (Windows'ta WSL2 ile). Python, PostgreSQL veya Redis gerekmez.

1. **Eski bilgisayarda** `tasimaya-hazirla.bat` dosyasina cift tiklayin.
   Veritabaninin yedegi `backups\` klasorune alinir.
2. `MacSogutma` klasorunun tamamini (USB, zip, bulut) yeni bilgisayara kopyalayin.
3. **Yeni bilgisayarda** `kur.bat` dosyasina cift tiklayin. Script:
   - Docker Desktop'i gerekirse baslatir,
   - `.env` yoksa `.env.example`'dan olusturur,
   - servisleri build edip acar (migration otomatik),
   - veritabani **bossa** `backups\` icindeki en yeni yedegi otomatik yukler
     (dolu veritabaninin uzerine asla yazmaz),
   - tarayicida uygulamayi acar.

`kur.bat` her zaman guvenle tekrar calistirilabilir; sistemi baslatmak icin de kullanilabilir.

**Koruma:** Ayni bilgisayarda baska bir klasorden kurulmus `MacSogutma` varsa (ornegin D:'de kuruluyken
E:'deki kopyayi calistirmak) `kur.bat` ve `tasimaya-hazirla.bat` hicbir sey yapmadan durur; aksi halde
iki kurulum ayni container ve veritabanini kullanip birbirini bozardi. Ayrica web portu (varsayilan 8000)
baska bir programdaysa uyarir. Ikisini bilerek ayri calistirmak icin kopyanin `.env` dosyasina
`COMPOSE_PROJECT_NAME=macsogutma_2` ve `WEB_PORT=8001` ekleyin.

## Git ile Kurulum

```
git clone https://github.com/eserkyan/MacSogutma.git
cd MacSogutma
docker compose up --build -d
```

Uygulama: `http://localhost:8000`

- `.env` dosyasi **zorunlu degildir**; yoksa varsayilan (simulasyon modu) degerler kullanilir.
  Ayar degistirmek icin `copy .env.example .env` (Linux/Mac: `cp .env.example .env`) yapip duzenleyin.
- Migration ve `collectstatic` web container'i acilirken otomatik calisir.
- Raporlar varsayilan olarak proje icindeki `media/` klasorune yazilir (`HOST_MEDIA_PATH` ile degistirilebilir).
- Ilk build internet ister (Docker imajlari ve Python paketleri). Sonrasinda arayuz internetsiz calisir;
  Bootstrap ve Chart.js `static/vendor/` altinda projeyle birlikte gelir.

Istege bagli:

```
docker compose exec web python manage.py seed_demo_data     # demo veri
docker compose exec web python manage.py createsuperuser    # /admin kullanicisi
```

## Yeni Bilgisayarda Kontrol Edilecek Ayarlar (.env)

- `PLC_HOST`: Gercek PLC'nin IP adresi. Container icinde `127.0.0.1` PLC degil container'in kendisidir.
- `PLC_SIMULATION_ENABLED`: Gercek PLC ile `False` yapin.
- `DJANGO_CSRF_TRUSTED_ORIGINS`: Arayuze baska cihazlardan erisilecekse `http://<makine-ip>:8000` ekleyin.
- `HOST_MEDIA_PATH`: Raporlarin yazilacagi klasor (orn. `C:/HVAC_Reports`).
- `WEB_PORT`: 8000 portu doluysa baska port (orn. `8080`).
- `DJANGO_SECRET_KEY`, `DJANGO_DEBUG`, `POSTGRES_PASSWORD`: Kalici kurulumda degistirin.

## Verileri Baska Bilgisayara Tasima

Veritabani Docker volume'unda durur; yedek alinmadan proje klasorunu kopyalamak verileri **tasimaz**.
`tasimaya-hazirla.bat` + `kur.bat` bunu otomatik yapar. Elle yapmak icin:

```
# Eski bilgisayar (Windows / Linux)
.\scripts\db_backup.ps1            |  sh scripts/db_backup.sh
# -> backups/hvac_YYYYMMDD_HHMMSS.dump olusur; bu dosyayi ve gerekiyorsa media/ klasorunu tasiyin.

# Yeni bilgisayar (once docker compose up --build -d)
.\scripts\db_restore.ps1 backups\hvac_....dump   |  sh scripts/db_restore.sh backups/hvac_....dump
```

`backups/` ve `media/` icerigi git'e eklenmez.

## Sik Kullanilan Komutlar

```
docker compose ps                 # servis durumu
docker compose logs -f web        # loglar (web / worker / beat)
docker compose down               # durdur (veriler korunur)
docker compose down -v            # durdur + veritabanini SIL
git pull && docker compose up --build -d   # guncelleme
```

## Ortam Degiskenleri

Temel olarak su alanlarin kontrol edilmesi gerekir:

- `DJANGO_SECRET_KEY`
- `DJANGO_DEBUG`
- `DJANGO_ALLOWED_HOSTS`
- `DJANGO_CSRF_TRUSTED_ORIGINS`
- `POSTGRES_DB`
- `POSTGRES_USER`
- `POSTGRES_PASSWORD`
- `POSTGRES_HOST`
- `POSTGRES_PORT`
- `REDIS_URL`
- `CELERY_BROKER_URL`
- `CELERY_RESULT_BACKEND`
- `PLC_HOST`
- `PLC_PORT`
- `MODBUS_UNIT_ID`
- `MODBUS_TIMEOUT_SEC`
- `PLC_SIMULATION_ENABLED`
- `FAST_POLL_MS`
- `HISTORY_SYNC_ENABLED`
- `MAX_HISTORY_RECORDS_PER_CYCLE`
- `HISTORY_SYNC_BATCH_SIZE`
- `TIME_SYNC_ENABLED`
- `TIME_SYNC_INTERVAL_SEC`
- `TIME_SYNC_DRIFT_THRESHOLD_SEC`
- `REPORT_ROOT_PATH`
- `HOST_MEDIA_PATH`
- `STATIC_ROOT`
- `MEDIA_ROOT`
- `LOG_LEVEL`

## Gelistirme Notlari

- Gercek `pymodbus` entegrasyonu icin `apps/plc/services/modbus_client.py` icindeki simulation katmani gercek register okuma/yazma ile degistirilmelidir.
- Production icin migration dosyalari sabit ve tutarli sekilde repo icinde tutulmalidir.
- Docker ile rapor ciktilari host makinede `HOST_MEDIA_PATH` altina yazilir.
- Yeni bilgisayarda kurulum yaparken `.env.example` dosyasini baz almaniz yeterlidir.
