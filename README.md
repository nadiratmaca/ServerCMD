<<<<<<< HEAD
Sunucu üzerinde çeşitli işlemler yapmak için oluşturulmış script kütüphanesi .
=======
# wserver/cmd

Bu klasör, sunucuda sık kullanılan site ve Docker yönetimi scriptlerini içerir. Her bir script kendi görevini yapan küçük yardımcı araç olarak tasarlanmıştır.

## Genel Yapı

- `cf-setdns.py` : Cloudflare DNS kayıtlarını güncellemek için Python CLI.
- `setdns.sh` : `cf-setdns.py` için PATH üzerinden çağrılabilen shell wrapper.
- `setenv.sh` : WordPress proje dizininde `.env` dosyası oluşturmak / güncellemek için interaktif betik.
- `setdb.sh` : `.env` içindeki veritabanı bilgileri ile MariaDB içinde WordPress DB ve kullanıcı oluşturur.
- `setcompose.sh` : Tek bir kaynak `docker-compose.yml` dosyasını proje dizinlerine toplu dağıtır.
- `site-start.sh` : Alt dizinlerdeki Docker Compose projelerini sırayla `docker compose up -d` ile başlatır.
- `site-status.sh` : Belirtilen klasördeki domain şeklindeki alt dizinleri tarayıp HTTP durum kodlarını gösterir.
- `scan-wp.sh` : WPScan kullanarak WordPress site taraması yapar.
- `scan-port.sh` : TCP port taraması yapar; dosya veya tek satır hedef desteği var.
- `docker-action.sh` : Docker Compose projelerini `start`, `stop`, `restart`, `pull` gibi toplu işlemlerle yönetir.
- `cmd.sh` : Alt dizinlerde komut çalıştırmak için genel yardımcı betik.
- `stat.sh` : Docker container CPU / bellek kullanımını sıralı şekilde gösterir.

## Öne Çıkan Kullanımlar

### Cloudflare DNS güncelleme

`cf-setdns.py` scripti şu amaçla çalışır:
- `.env` veya environment değişkenlerinden `CF_API_TOKEN`, `DOMAIN`, `TARGET_IP`, `PROXIED`, `TTL` bilgilerini alır
- Cloudflare hesabındaki doğru zone'u otomatik bulur veya seçim ister
- Yalnızca `domain` ve `www.domain` kayıtlarını günceller/oluşturur
- Diğer DNS kayıtlarına dokunmaz

Kullanım:

```bash
setdns.sh example.com
```

> Not: `setdns.sh` wrapper, kendi bulunduğu dizinden `cf-setdns.py` dosyasını çağırır. Bu nedenle `/wserver/cmd` dizinini PATH'e ekleyip her yerden `setdns.sh` ile çalışabilirsiniz.

### `.env` yönetimi

`setenv.sh` WordPress proje dizininizde `.env` dosyasını otomatik oluşturur veya günceller. Mevcut değerleri okur, kullanıcıya sorar ve DB prefix / tema gibi değerleri organize eder.

### Veritabanı oluşturma

`setdb.sh` `/www/mayday/...` gibi proje klasörlerinde `.env` içindeki DB ayarlarına göre MariaDB içinde database ve kullanıcı oluşturur.

### Docker Compose toplu yönetimi

- `setcompose.sh` : Kaynak `docker-compose.yml` dosyasını projelere kopyalar.
- `site-start.sh` : Alt dizinlerdeki compose projelerini `up -d` ile başlatır.
- `docker-action.sh` : `-start`, `-stop`, `-restart`, `-pull` komutlarıyla mevcut compose projelerinde işlem yapar.

### Site / port kontrolü

- `site-status.sh` : Klasör adı URL biçiminde olan alt dizinleri tarar ve HTTP durumlarını raporlar.
- `scan-wp.sh` : Docker içinden WPScan ile WordPress güvenlik taraması yapar.
- `scan-port.sh` : IP/domain:port listesini tarar.
- `stat.sh` : Docker container kullanım istatistiklerini gösterir.

## PATH kullanımı

Sunucuda bu klasörü PATH'e eklemek için `.bashrc` veya `.profile` içine aşağıdaki satırı ekleyebilirsiniz:

```bash
export PATH="/wserver/cmd:$PATH"
```

Sonra shell yeniden açıldıktan sonra:

```bash
setdns.sh example.com
site-start.sh
scan-port.sh google.com:80,443
```

## Dosya adı önerisi

Mevcut adlandırma yeterli seviyede açıklayıcı olsa da, isterseniz daha standart hale getirmek için öneriler:

- `cf-setdns.py` → `cloudflare-setdns.py`
- `setdns.sh` → `cf-setdns.sh`
- `scan-wp.sh` → `wpscan.sh`
- `scan-port.sh` → `port-scan.sh`
- `site-start.sh` → `compose-start.sh`
- `site-status.sh` → `site-health.sh`

Ancak şu anki isimler de işlevlerini yeterince yansıtıyor.

## Ek Notlar

- `cf-setdns.py` sadece `A` kaydı ve `www` için `CNAME` kaydıyla ilgileniyor.
- Diğer DNS kayıtları (`MX`, `TXT`, vb.) korunur.
- `setdns.sh` PATH içinde olduğunda, bulunduğunuz dizinden bağımsız olarak çalışır.
>>>>>>> adc2475 (Readme eklendi)
