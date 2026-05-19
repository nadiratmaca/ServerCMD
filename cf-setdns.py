#!/usr/bin/env python3
"""
Update Cloudflare records for a domain and its www subdomain.

This script uses the same .env support as list_cf_accounts.py.
It discovers the correct zone for the target domain, asks when necessary,
then creates or updates the root A record and www CNAME record.
"""
import os
import sys
import json
import urllib.request
import urllib.error
import urllib.parse

CF_API_BASE = 'https://api.cloudflare.com/client/v4'


def load_env(path):
    env = dict(os.environ)
    if not os.path.exists(path):
        return env
    with open(path, 'r', encoding='utf-8') as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith('#') or '=' not in line:
                continue
            key, value = line.split('=', 1)
            key = key.strip()
            value = value.strip()
            if (value.startswith('"') and value.endswith('"')) or (value.startswith("'") and value.endswith("'")):
                value = value[1:-1]
            env[key] = value
    return env


def prompt_for_value(key, label, env, required=False):
    existing = env.get(key)
    if existing:
        return existing
    while True:
        answer = input(f'{label}: ').strip()
        if answer:
            return answer
        if not required:
            return ''
        print(f'{label} gerekli.')


def get_token_value(env):
    token = env.get('CF_API_TOKEN') or env.get('CLOUDFLARE_API_TOKEN') or env.get('CF_TOKEN') or env.get('TOKEN')
    if not token:
        token = prompt_for_value('CF_API_TOKEN', 'Cloudflare API token', env, required=True)
    token = token.strip()
    if token.lower().startswith('bearer '):
        token = token.split(None, 1)[1]
    return token


def info(message):
    print(f'[info] {message}', file=sys.stderr)


def warn(message):
    print(f'[warn] {message}', file=sys.stderr)


def error(message):
    print(f'[error] {message}', file=sys.stderr)



def get_public_ip():
    try:
        with urllib.request.urlopen('https://ipv4.icanhazip.com', timeout=15) as r:
            return r.read().decode('utf-8').strip()
    except Exception as e:
        print('Failed to determine public IP:', e, file=sys.stderr)
        sys.exit(4)


def request_json(url, token, method='GET', data=None):
    headers = {
        'Authorization': f'Bearer {token}',
        'Content-Type': 'application/json'
    }
    if data is not None:
        data = json.dumps(data).encode('utf-8')
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=20) as resp:
            return json.load(resp)
    except urllib.error.HTTPError as e:
        payload = e.read().decode('utf-8', 'replace')
        try:
            err = json.loads(payload)
            print('HTTP Error:', e.code, json.dumps(err, indent=2), file=sys.stderr)
        except Exception:
            print('HTTP Error:', e.code, payload, file=sys.stderr)
        sys.exit(3)
    except Exception as e:
        print('Request failed:', e, file=sys.stderr)
        sys.exit(4)


def fetch_accounts(token, page=1, per_page=50):
    url = f'{CF_API_BASE}/accounts?page={page}&per_page={per_page}'
    return request_json(url, token)


def fetch_all_accounts(token, per_page=50):
    all_accounts = []
    page = 1
    while True:
        data = fetch_accounts(token, page=page, per_page=per_page)
        if not data.get('success'):
            print('Failed to list accounts:', json.dumps(data, indent=2), file=sys.stderr)
            sys.exit(5)
        all_accounts.extend(data.get('result', []) or [])
        info = data.get('result_info', {}) or {}
        if page >= info.get('total_pages', 1):
            break
        page += 1
    return all_accounts


def fetch_zones(token, domain, account_id=None, page=1, per_page=50):
    q = urllib.parse.urlencode({'name': domain, 'page': page, 'per_page': per_page})
    if account_id:
        q += '&' + urllib.parse.urlencode({'account.id': account_id})
    url = f'{CF_API_BASE}/zones?{q}'
    return request_json(url, token)


def fetch_all_zones(token, domain, account_id=None, per_page=50):
    all_zones = []
    page = 1
    while True:
        data = fetch_zones(token, domain, account_id=account_id, page=page, per_page=per_page)
        if not data.get('success'):
            print('Failed to list zones:', json.dumps(data, indent=2), file=sys.stderr)
            sys.exit(6)
        all_zones.extend(data.get('result', []) or [])
        info = data.get('result_info', {}) or {}
        if page >= info.get('total_pages', 1):
            break
        page += 1
    return all_zones


def choose_from_list(items, prompt):
    for i, item in enumerate(items, start=1):
        print(f'{i}. {item}')
    while True:
        choice = input(prompt).strip()
        if not choice:
            return None
        if choice.isdigit():
            idx = int(choice)
            if 1 <= idx <= len(items):
                return idx - 1
        print('Geçersiz seçim, tekrar deneyin.')


def ask_yes_no(prompt, default=False):
    yes = {'y', 'yes', 'e', 'evet'}
    no = {'n', 'no', 'h', 'hayir', 'hayır'}
    prompt_label = 'Y/n' if default else 'y/N'
    while True:
        answer = input(f'{prompt} [{prompt_label}] ').strip().lower()
        if not answer:
            return default
        if answer in yes:
            return True
        if answer in no:
            return False
        print('Lütfen evet veya hayır ile cevap verin.')


def find_zone_for_domain(token, domain, account_id=None):
    zones = fetch_all_zones(token, domain, account_id=account_id)
    if not zones:
        return []
    return [
        {
            'zone_id': z.get('id', ''),
            'zone_name': z.get('name', ''),
            'account_id': z.get('account', {}).get('id', '') if z.get('account') else account_id or '',
            'account_name': z.get('account', {}).get('name', '') if z.get('account') else '',
        }
        for z in zones
    ]


def get_records_for_name(token, zone_id, record_name):
    query = urllib.parse.urlencode({'name': record_name, 'match': 'all'})
    url = f'{CF_API_BASE}/zones/{zone_id}/dns_records?{query}'
    data = request_json(url, token)
    return data.get('result', []) or []


def ensure_record(token, zone_id, record_name, target_ip, ttl=1, proxied=False):
    query = urllib.parse.urlencode({'name': record_name, 'match': 'all'})
    url = f'{CF_API_BASE}/zones/{zone_id}/dns_records?{query}'
    data = request_json(url, token)
    existing_a = None
    conflict = None
    for rec in data.get('result', []) or []:
        if rec.get('name') != record_name:
            continue
        if rec.get('type') == 'A':
            existing_a = rec
            break
        conflict = rec
    if conflict is not None and existing_a is None:
        print(f'{record_name} için farklı tipte mevcut kayıt bulundu: {conflict.get("type")} - {conflict.get("content")}. Atlanıyor.')
        return True
    body = {
        'type': 'A',
        'name': record_name,
        'content': target_ip,
        'ttl': ttl,
        'proxied': proxied,
    }
    if existing_a:
        if existing_a.get('content') == target_ip and existing_a.get('proxied') == proxied and existing_a.get('ttl') == ttl:
            print(f'{record_name} zaten güncel: {target_ip}')
            return True
        update_url = f'{CF_API_BASE}/zones/{zone_id}/dns_records/{existing_a.get("id")}'
        result = request_json(update_url, token, method='PUT', data=body)
        if result.get('success'):
            print(f'{record_name} güncellendi: {target_ip}')
            return True
        print('Kayıt güncelleme başarısız:', json.dumps(result, indent=2), file=sys.stderr)
        return False
    create_url = f'{CF_API_BASE}/zones/{zone_id}/dns_records'
    result = request_json(create_url, token, method='POST', data=body)
    if result.get('success'):
        print(f'{record_name} oluşturuldu: {target_ip}')
        return True
    print('Kayıt oluşturma başarısız:', json.dumps(result, indent=2), file=sys.stderr)
    return False


def ensure_cname_record(token, zone_id, record_name, target_name, ttl=1, proxied=True):
    query = urllib.parse.urlencode({'name': record_name, 'match': 'all'})
    url = f'{CF_API_BASE}/zones/{zone_id}/dns_records?{query}'
    data = request_json(url, token)
    existing_cname = None
    conflict = None
    for rec in data.get('result', []) or []:
        if rec.get('name') != record_name:
            continue
        if rec.get('type') == 'CNAME':
            existing_cname = rec
            break
        conflict = rec
    if conflict is not None and existing_cname is None:
        print(f'{record_name} için mevcut çatışan kayıt bulundu: {conflict.get("type")} - {conflict.get("content")}. CNAME oluşturulmayacak.')
        return True
    body = {
        'type': 'CNAME',
        'name': record_name,
        'content': target_name,
        'ttl': ttl,
        'proxied': proxied,
    }
    if existing_cname:
        if existing_cname.get('content') == target_name and existing_cname.get('proxied') == proxied and existing_cname.get('ttl') == ttl:
            print(f'{record_name} zaten güncel CNAME: {target_name}')
            return True
        update_url = f'{CF_API_BASE}/zones/{zone_id}/dns_records/{existing_cname.get("id")}'
        result = request_json(update_url, token, method='PUT', data=body)
        if result.get('success'):
            print(f'{record_name} CNAME kaydı güncellendi: {target_name}')
            return True
        print('CNAME kaydı güncelleme başarısız:', json.dumps(result, indent=2), file=sys.stderr)
        return False
    create_url = f'{CF_API_BASE}/zones/{zone_id}/dns_records'
    result = request_json(create_url, token, method='POST', data=body)
    if result.get('success'):
        print(f'{record_name} CNAME kaydı oluşturuldu: {target_name}')
        return True
    print('CNAME kaydı oluşturma başarısız:', json.dumps(result, indent=2), file=sys.stderr)
    return False


def main():
    env = load_env('.env')
    token = get_token_value(env)
    domain = None
    if len(sys.argv) > 1 and not sys.argv[1].startswith('--'):
        domain = sys.argv[1]
    else:
        domain = env.get('DOMAIN')

    if not domain:
        domain = prompt_for_value('DOMAIN', 'Domain', env, required=True)

    target_ip = env.get('TARGET_IP') or env.get('IP_ADDRESS') or get_public_ip()
    if env.get('TARGET_IP') or env.get('IP_ADDRESS'):
        info('Hedef IP ortamdan veya .env dosyasından alındı.')
    else:
        info(f'Bulunan hedef IP: {target_ip}')

    proxied_env = env.get('PROXIED')
    if proxied_env is None:
        proxied = ask_yes_no('Cloudflare proxy (orange cloud) aktif olsun mu?', default=True)
    else:
        proxied = proxied_env.strip().lower() in {'1', 'true', 'yes', 'evet'}

    ttl_val = env.get('TTL', '1').strip() if env.get('TTL') is not None else '1'
    ttl = int(ttl_val) if ttl_val.isdigit() and int(ttl_val) > 0 else 1

    specific_account = env.get('CF_ACCOUNT_ID')
    candidate_zones = find_zone_for_domain(token, domain, account_id=specific_account)

    if not candidate_zones and specific_account:
        print(f'Bu tokenle ve account_id={specific_account} parametresiyle domain bulunamadı.', file=sys.stderr)
        sys.exit(3)

    if not candidate_zones:
        print(f"Domain '{domain}' bu tokenle doğrudan bulunamadı. Hesap listesi taranıyor...")
        accounts = fetch_all_accounts(token)
        choices = []
        for acct in accounts:
            z = find_zone_for_domain(token, domain, account_id=acct.get('id'))
            if z:
                choices.extend(z)
        if not choices:
            print(f"Domain '{domain}' hiç bir hesabın zone’larında bulunamadı.")
            sys.exit(4)
        candidate_zones = choices

    if len(candidate_zones) > 1:
        print('Birden fazla eşleşen zone bulundu:')
        display = [f"{z['zone_name']} ({z['account_name']} / {z['account_id']})" for z in candidate_zones]
        idx = choose_from_list(display, 'Hangi zone kullanılacak? ')
        if idx is None:
            print('Seçim yapılmadı, çıkılıyor.')
            sys.exit(1)
        selected = candidate_zones[idx]
    else:
        selected = candidate_zones[0]

    print('\nSeçilen zone:')
    print(f'  - {selected["zone_name"]} ({selected["zone_id"]})')
    print(f'  - hesabı: {selected["account_name"]} ({selected["account_id"]})')
    zone_id = selected['zone_id']
    if not zone_id:
        print('Zone ID alınamadı.', file=sys.stderr)
        sys.exit(5)

    record_names = [domain, f'www.{domain}']
    records_preview = {}
    for name in record_names:
        records_preview[name] = get_records_for_name(token, zone_id, name)

    print('\nBu işlem sadece domain ve www subdomain kayıtları üzerinde çalışacaktır; diğer DNS kayıtları korunacaktır.')
    print('Mevcut DNS kayıtları --------------------------')
    for name in record_names:
        recs = records_preview[name]
        print(f'\n  - {name}')
        if not recs:
            print('      - kayıt yok')
            continue
        for rec in recs:
            print(f"      - {rec.get('type')} {rec.get('content')}")
            print(f"          - ttl={rec.get('ttl')}")
            print(f"          - proxied={rec.get('proxied')}")
            print(f"          - id={rec.get('id')}")

    print('\nÖnerilen değişiklikler ----------------------------')
    for name in record_names:
        recs = records_preview[name]
        print(f'\n  - {name}')
        if name == f'www.{domain}':
            conflict = next((r for r in recs if r.get('type') not in {'CNAME', 'A'}), None)
            existing_cname = next((r for r in recs if r.get('type') == 'CNAME'), None)
            existing_a = next((r for r in recs if r.get('type') == 'A'), None)
            if existing_cname:
                print(f'      - CNAME kaydı güncellenecek -> {domain}')
                print('      - ttl=auto')
                print(f'      - proxied={proxied}')
            elif existing_a:
                print('      - mevcut A kaydı var, CNAME oluşturulmayacak (conflict)')
            elif conflict:
                print(f'      - mevcut {conflict.get("type")} kaydı var, CNAME oluşturulmayacak')
            else:
                print(f'      - CNAME kaydı oluşturulacak -> {domain}')
                print('      - ttl=auto')
                print(f'      - proxied={proxied}')
        else:
            conflict = next((r for r in recs if r.get('type') != 'A'), None)
            existing_a = next((r for r in recs if r.get('type') == 'A'), None)
            if conflict and not existing_a:
                print(f'      - mevcut {conflict.get("type")} kaydı var, A kaydı eklenmeyecek.')
            else:
                if existing_a:
                    print(f'      - A kaydı güncellenecek -> {target_ip}')
                    print('      - ttl=auto')
                    print(f'      - proxied={proxied}')
                else:
                    print(f'      - A kaydı oluşturulacak -> {target_ip}')
                    print('      - ttl=auto')
                    print(f'      - proxied={proxied}')

    if not ask_yes_no('\nDeğişiklikleri uygulamak istiyor musunuz?', default=False):
        print('İşlem iptal edildi.')
        sys.exit(0)

    ok1 = ensure_record(token, zone_id, domain, target_ip, ttl=ttl, proxied=proxied)
    ok2 = ensure_cname_record(token, zone_id, f'www.{domain}', domain, ttl=ttl, proxied=proxied)
    if not (ok1 and ok2):
        sys.exit(6)
    print('DNS kayıtları başarıyla güncellendi.')


if __name__ == '__main__':
    main()
