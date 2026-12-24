#!/usr/bin/env python3
"""毛孩子之家 本地服务：托管页面 + 共用存档 + 相册。只监听 127.0.0.1，只用标准库。

壁纸（Plash）和网页版（Chrome）是两个浏览器，各自的 localStorage 不通，所以存档放在这里。
同一时间只有一个"主"（leader）负责写存档，其余的跟着读：
  网页版在前台 prio=2 > 壁纸 prio=1；心跳超过 HEARTBEAT_TTL 秒没来就不算数。
"""
import json, os, re, sys, time, base64, threading, shutil, subprocess
from http.server import ThreadingHTTPServer, SimpleHTTPRequestHandler
from urllib.parse import urlparse, parse_qs

ROOT = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(ROOT, 'data')
PHOTOS = os.path.join(DATA, 'photos')
SAVE_FILE = os.path.join(DATA, 'save.json')
PHOTO_INDEX = os.path.join(DATA, 'photos.json')
HEARTBEAT_TTL = 15
MAX_BODY = 8 * 1024 * 1024
MAX_PHOTOS = 240
MAX_DIARY = 600
os.makedirs(PHOTOS, exist_ok=True)

lock = threading.Lock()

# ---------- 实时天气：杭州，Open-Meteo（免费、无 key），最多 15 分钟查一次 ----------
WEATHER_CITY = {'name': '杭州', 'lat': 30.27, 'lon': 120.16}  # 只到城市级别
WEATHER_TTL = 15 * 60
weather_cache = {'t': 0, 'data': None}
weather_lock = threading.Lock()


def wmo_to_kind(code, cloud):
    if code in (71, 73, 75, 77, 85, 86):
        return 'snow'
    if 51 <= code <= 67 or 80 <= code <= 82 or code >= 95:
        return 'rain'
    if code in (3, 45, 48) or (code == 2 and cloud >= 60):
        return 'cloudy'
    return 'clear'


WMO_LABEL = {0: '晴', 1: '晴', 2: '少云', 3: '阴', 45: '雾', 48: '雾', 51: '毛毛雨', 53: '毛毛雨', 55: '毛毛雨', 56: '冻毛毛雨', 57: '冻毛毛雨',
             61: '小雨', 63: '中雨', 65: '大雨', 66: '冻雨', 67: '冻雨', 71: '小雪', 73: '中雪', 75: '大雪', 77: '雪粒',
             80: '阵雨', 81: '阵雨', 82: '暴雨', 85: '阵雪', 86: '大阵雪', 95: '雷阵雨', 96: '雷阵雨', 99: '雷阵雨'}


def get_weather():
    with weather_lock:
        now = time.time()
        if weather_cache['data'] and now - weather_cache['t'] < WEATHER_TTL:
            return weather_cache['data']
        url = ('https://api.open-meteo.com/v1/forecast?latitude=%.2f&longitude=%.2f'
               '&current=temperature_2m,weather_code,is_day,cloud_cover,precipitation,snowfall,wind_speed_10m&timezone=Asia%%2FShanghai'
               % (WEATHER_CITY['lat'], WEATHER_CITY['lon']))
        try:
            # 用系统自带的 curl（走 macOS 钥匙串里的证书；python.org 版 Python 默认没装证书，直接 HTTPS 会校验失败）
            out = subprocess.run(['/usr/bin/curl', '-sS', '-m', '8', '-A', 'pet-home-local/1.0', url], capture_output=True, text=True, timeout=12)
            if out.returncode != 0:
                raise RuntimeError(out.stderr.strip() or 'curl failed')
            cur = json.loads(out.stdout)['current']
            code, cloud = int(cur.get('weather_code', 0)), float(cur.get('cloud_cover', 0))
            precip, snow = float(cur.get('precipitation', 0) or 0), float(cur.get('snowfall', 0) or 0)
            kind = wmo_to_kind(code, cloud)
            # 雨雪大小：0.3（毛毛雨/零星小雪）~ 1（大雨/大雪）
            inten = 0
            if kind == 'rain':
                inten = max(.3, min(1, .3 + precip / 4))
            elif kind == 'snow':
                inten = max(.3, min(1, .3 + snow / 1.5))
            data = {'ok': True, 'city': WEATHER_CITY['name'], 'kind': kind, 'code': code, 'label': WMO_LABEL.get(code, ''),
                    'temp': cur.get('temperature_2m'), 'cloud': cloud, 'wind': cur.get('wind_speed_10m'), 'inten': inten,
                    'time': cur.get('time'), 'fetched': int(now * 1000)}
            weather_cache.update(t=now, data=data)
            return data
        except Exception as e:
            if weather_cache['data']:  # 查不到就先用上一次的
                return dict(weather_cache['data'], stale=True)
            weather_cache['t'] = now - WEATHER_TTL + 120  # 失败了 2 分钟后再试
            return {'ok': False, 'why': str(e)[:120]}

clients = {}  # id -> {'prio': int, 'seen': float}


def read_json(path, default):
    try:
        with open(path, encoding='utf-8') as f:
            return json.load(f)
    except Exception:
        return default


def write_json(path, obj):
    tmp = path + '.tmp'
    with open(tmp, 'w', encoding='utf-8') as f:
        json.dump(obj, f, ensure_ascii=False)
    os.replace(tmp, path)  # 原子替换，写一半断电也不会坏


def leader():
    now = time.time()
    alive = [(c['prio'], c['seen'], cid) for cid, c in clients.items() if now - c['seen'] < HEARTBEAT_TTL and c['prio'] > 0]
    if not alive:
        return None
    alive.sort(reverse=True)
    return alive[0][2]


def merge_save(old, new):
    """日记取并集（按时间+内容去重），FLAGS 合并，其余以新的为准。"""
    if not old:
        return new
    seen, diary = set(), []
    for e in (old.get('diary') or []) + (new.get('diary') or []):
        k = (e.get('ts'), e.get('text'))
        if k in seen:
            continue
        seen.add(k)
        diary.append(e)
    diary.sort(key=lambda e: e.get('ts') or 0)
    out = dict(new)
    out['diary'] = diary[-MAX_DIARY:]
    flags = dict(old.get('flags') or {})
    flags.update(new.get('flags') or {})
    for k in [k for k in flags if re.match(r'(sun_|weed).*\d{4}-\d+-\d+$', k)]:
        del flags[k]  # 老版本每天每只记一个带日期的标记，越积越多
    out['flags'] = flags
    return out


class Handler(SimpleHTTPRequestHandler):
    def __init__(self, *a, **kw):
        super().__init__(*a, directory=ROOT, **kw)

    def log_message(self, fmt, *args):
        pass  # 静默，壁纸一直开着日志会很吵

    def end_headers(self):
        if self.path.startswith('/api/'):
            self.send_header('Cache-Control', 'no-store')
        super().end_headers()

    # ---------- 小工具 ----------
    def send_json(self, obj, code=200):
        body = json.dumps(obj, ensure_ascii=False).encode('utf-8')
        self.send_response(code)
        self.send_header('Content-Type', 'application/json; charset=utf-8')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def read_body(self):
        n = int(self.headers.get('Content-Length') or 0)
        if n <= 0 or n > MAX_BODY:
            return None
        try:
            return json.loads(self.rfile.read(n).decode('utf-8'))
        except Exception:
            return None

    def q(self):
        return {k: v[0] for k, v in parse_qs(urlparse(self.path).query).items()}

    # ---------- 路由 ----------
    def do_GET(self):
        path = urlparse(self.path).path
        if path == '/api/state':
            q = self.q()
            cid, prio = q.get('id', ''), int(q.get('prio', '0') or 0)
            with lock:
                if cid:
                    clients[cid] = {'prio': prio, 'seen': time.time()}
                save = read_json(SAVE_FILE, None)
                return self.send_json({'leader': leader(), 'save': save})
        if path == '/api/photos':
            with lock:
                return self.send_json(read_json(PHOTO_INDEX, []))
        if path == '/api/weather':
            return self.send_json(get_weather())
        if path.startswith('/data/') and not path.startswith('/data/photos/'):
            return self.send_error(404)  # 存档文件不直接对外
        return super().do_GET()

    def do_POST(self):
        path = urlparse(self.path).path
        if path == '/api/save':  # sendBeacon 只能 POST，所以存档 POST/PUT 都收
            return self.handle_save()
        if path == '/api/bye':  # 页面关掉/切后台时告别，立刻让出"主"
            with lock:
                clients.pop(self.q().get('id', ''), None)
            return self.send_json({'ok': True})
        if path == '/api/photos':
            rec = self.read_body()
            if not rec or not isinstance(rec.get('url'), str):
                return self.send_json({'ok': False}, 400)
            m = re.match(r'data:image/jpeg;base64,(.+)$', rec['url'])
            pid = re.sub(r'[^0-9A-Za-z_]', '', str(rec.get('id') or int(time.time() * 1000)))[:40]
            if not m or not pid:
                return self.send_json({'ok': False}, 400)
            with lock:
                with open(os.path.join(PHOTOS, pid + '.jpg'), 'wb') as f:
                    f.write(base64.b64decode(m.group(1)))
                idx = [x for x in read_json(PHOTO_INDEX, []) if x.get('id') != pid]
                idx.append({'id': pid, 'ts': rec.get('ts') or int(time.time() * 1000), 'caption': str(rec.get('caption') or '')[:80], 'url': f'/data/photos/{pid}.jpg'})
                idx.sort(key=lambda x: x['ts'], reverse=True)
                for old in idx[MAX_PHOTOS:]:
                    try:
                        os.remove(os.path.join(PHOTOS, old['id'] + '.jpg'))
                    except OSError:
                        pass
                write_json(PHOTO_INDEX, idx[:MAX_PHOTOS])
            return self.send_json({'ok': True, 'id': pid})
        return self.send_error(404)

    def do_PUT(self):
        if urlparse(self.path).path == '/api/save':
            return self.handle_save()
        return self.send_error(404)

    def do_DELETE(self):
        m = re.match(r'^/api/photos/([0-9A-Za-z_]+)$', urlparse(self.path).path)
        if not m:
            return self.send_error(404)
        pid = m.group(1)
        with lock:
            idx = [x for x in read_json(PHOTO_INDEX, []) if x.get('id') != pid]
            write_json(PHOTO_INDEX, idx)
            try:
                os.remove(os.path.join(PHOTOS, pid + '.jpg'))
            except OSError:
                pass
        return self.send_json({'ok': True})

    def handle_save(self):
        cid = self.q().get('id', '')
        body = self.read_body()
        if not isinstance(body, dict) or not isinstance(body.get('pets'), list):
            return self.send_json({'ok': False, 'why': 'bad body'}, 400)
        with lock:
            ld = leader()
            if ld and cid and ld != cid:
                return self.send_json({'ok': False, 'why': 'not leader', 'leader': ld}, 409)
            old = read_json(SAVE_FILE, None)
            new = merge_save(old, body)
            new['writer'] = cid
            new['serverT'] = int(time.time() * 1000)
            if os.path.exists(SAVE_FILE):
                shutil.copyfile(SAVE_FILE, SAVE_FILE + '.bak')  # 留一份上一版
            write_json(SAVE_FILE, new)
        return self.send_json({'ok': True, 'serverT': new['serverT']})


if __name__ == '__main__':
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8765
    ThreadingHTTPServer(('127.0.0.1', port), Handler).serve_forever()
