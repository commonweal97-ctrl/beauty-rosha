#!/usr/bin/env python3
"""Flutter-карта (M-7a): lib/ + test/ → flutter_map.json (слои, классы, API, тесты, покрытие)."""
import json, os, re, sys
from datetime import datetime

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIB = os.path.join(ROOT, 'lib')
TEST = os.path.join(ROOT, 'test')

def layer_for(rel):
    if rel.startswith('lib/screens/'): return 'screen'
    if rel.startswith('lib/widgets/'): return 'widget'
    if rel.startswith('lib/providers/'): return 'provider'
    if rel.startswith('lib/services/'): return 'service'
    if rel.startswith('lib/core/'): return 'core'
    if rel.startswith('lib/models/'): return 'model'
    if rel.startswith('lib/config/'): return 'config'
    return 'other'

def kind_for(ext):
    e = ext or ''
    if 'StatefulWidget' in e: return 'stateful'
    if 'StatelessWidget' in e: return 'stateless'
    if 'ChangeNotifier' in e: return 'notifier'
    if 'CustomPainter' in e: return 'painter'
    return 'class'

class_re = re.compile(r'^class\s+([A-Za-z_][A-Za-z0-9_]*)(?:<[^>]*>)?\s+extends\s+([A-Za-z_][A-Za-z0-9_]*)')
api_re = re.compile(r"ApiService\.(get|post|put|delete)\(\s*'([^']+)'")
var_api_re = re.compile(r"ApiService\.(get|post|put|delete)\(\s*([a-zA-Z_][a-zA-Z0-9_]*)\s*[,)]")
# http.post(Uri.parse('.../api/...')) / Uri.parse('.../api/...')
uri_api_re = re.compile(r"Uri\.parse\(\s*['\"]([^'\"]*\/api\/[^'\"]+)['\"]")
classes = []
api_calls = []
total_lines = 0
# функция → route (из return '/api/...' в билдерах URL, напр. pickupPointsUrl)
func_routes = {}
_fr_re = re.compile(r"\breturn\s+'([^']*\/api\/[^']+)'")
_fn_re = re.compile(r"\b(?:String|Future<String>)\s+([a-zA-Z_][a-zA-Z0-9_]*)\s*\(")
for _dp, _, _fs in os.walk(LIB):
    for _fn in _fs:
        if not _fn.endswith('.dart'): continue
        try: _txt = open(os.path.join(_dp, _fn), encoding='utf-8').read()
        except Exception: continue
        _cur = None
        for _ln in _txt.splitlines():
            _fm = _fn_re.search(_ln)
            if _fm: _cur = _fm.group(1)
            if _cur:
                _rm = _fr_re.search(_ln)
                if _rm:
                    func_routes[_cur] = _rm.group(1).split('?')[0]
                    _cur = None
for dirpath, _, files in os.walk(LIB):
    for fn in files:
        if not fn.endswith('.dart'): continue
        full = os.path.join(dirpath, fn)
        rel = os.path.relpath(full, ROOT).replace(os.sep, '/')
        try: text = open(full, encoding='utf-8').read()
        except Exception: continue
        lines = text.count('\n') + 1
        total_lines += lines
        layer = layer_for(rel)
        file_classes = []
        for i, ln in enumerate(text.splitlines(), 1):
            m = class_re.match(ln.strip())
            if m:
                name, ext = m.group(1), m.group(2)
                c = {'name': name, 'file': rel, 'line': i, 'layer': layer,
                     'kind': kind_for(ext), 'extends': ext, 'lines': lines}
                classes.append(c); file_classes.append(name)
        # route в переменной: ApiService.get(url) → искать url = '...'
        for i, ln in enumerate(text.splitlines(), 1):
            vm = var_api_re.search(ln)
            if vm:
                var = vm.group(2)
                assign = re.search(r"\b" + re.escape(var) + r"\s*=\s*'([^']+)'", text)
                if assign:
                    _route = assign.group(1).split('?')[0]
                    api_calls.append({'method': vm.group(1), 'route': _route,
                                      'class': file_classes[0] if file_classes else '', 'file': rel, 'line': i})
                else:
                    # var = func(...) — искать route функции в func_routes
                    fcall = re.search(r"\b" + re.escape(var) + r"\s*=\s*([a-zA-Z_][a-zA-Z0-9_]*)\s*\(", text)
                    if fcall and fcall.group(1) in func_routes:
                        api_calls.append({'method': vm.group(1), 'route': func_routes[fcall.group(1)],
                                          'class': file_classes[0] if file_classes else '', 'file': rel, 'line': i})
            for m in api_re.finditer(ln):
                _route = m.group(2).split('?')[0]
                api_calls.append({'method': m.group(1), 'route': _route,
                                  'class': file_classes[0] if file_classes else '', 'file': rel, 'line': i})
            # Uri.parse('.../api/...') — http-клиент (js-error, app-poll, rum...)
            um = uri_api_re.search(ln)
            if um:
                _raw = um.group(1)
                _route = _raw.split('?')[0]
                # нормализовать: убрать домен/интерполяцию до /api/
                _idx = _route.find('/api/')
                if _idx >= 0:
                    _route = _route[_idx:]
                api_calls.append({'method': 'http', 'route': _route,
                                  'class': file_classes[0] if file_classes else '', 'file': rel, 'line': i})
        # многострочные вызовы: ApiService.get(\n  '/api/...') — по всему тексту
        for m in api_re.finditer(text):
            _route = m.group(2).split('?')[0]
            _ln = text[:m.start()].count('\n') + 1
            # не дублировать (если уже добавлено построчно)
            if not any(a['route'] == _route and a['file'] == rel and a['line'] == _ln for a in api_calls):
                api_calls.append({'method': m.group(1), 'route': _route,
                                  'class': file_classes[0] if file_classes else '', 'file': rel, 'line': _ln})

# --- тесты: import package:beauty_rosha/... → class ---
file_to_classes = {}
for c in classes: file_to_classes.setdefault(c['file'], []).append(c['name'])
tests = []
class_tests = {}
for dirpath, _, files in os.walk(TEST):
    for fn in files:
        if not fn.endswith('_test.dart'): continue
        full = os.path.join(dirpath, fn)
        rel = os.path.relpath(full, ROOT).replace(os.sep, '/')
        tname = fn.replace('.dart', '')
        try: text = open(full, encoding='utf-8').read()
        except Exception: continue
        target = ''
        m = re.search(r"import\s+'package:beauty_rosha/([^']+)'", text)
        if m:
            cand = 'lib/' + m.group(1).replace('.dart', '.dart')
            cl = file_to_classes.get(cand, [])
            if cl: target = cl[0]
        if not target:
            target = re.sub(r'_test$', '', tname)
        tests.append({'test': tname, 'class': target, 'file': rel})
        if target: class_tests.setdefault(target, []).append(tname)

# --- API-дубли: route → classes ---
route_to_classes = {}
for a in api_calls: route_to_classes.setdefault(a['route'], set()).add(a['class'])
api_dups = {r: sorted(cs) for r, cs in route_to_classes.items() if len(cs) > 1}

# --- слои: агрегат ---
layer_stats = {}
for c in classes:
    l = layer_stats.setdefault(c['layer'], {'classes': 0, 'lines': 0})
    l['classes'] += 1; l['lines'] += c['lines']

# --- файлы-тяжеловесы ---
heavy = []
for c in classes:
    heavy.append({'file': c['file'], 'lines': c['lines']})
seen = {}
for h in heavy:
    if h['file'] not in seen: seen[h['file']] = h['lines']
heavy_top = sorted(({'file': f, 'lines': n} for f, n in seen.items()), key=lambda x: -x['lines'])[:15]

all_names = [c['name'] for c in classes]
uncovered = sorted([n for n in all_names if n not in class_tests])

out = {
    'generated_at': datetime.now().strftime('%Y-%m-%d %H:%M:%S'),
    'files': len(seen), 'lines_total': total_lines,
    'classes_count': len(classes), 'tests_count': len(tests),
    'covered_classes_count': len([n for n in all_names if n in class_tests]),
    'classes': classes, 'tests': tests, 'class_tests': class_tests,
    'uncovered': uncovered, 'layer_stats': layer_stats,
    'api_calls': api_calls, 'api_routes_count': len(route_to_classes),
    'api_dups': api_dups, 'heavy_files': heavy_top,
}
os.makedirs(os.path.join(ROOT, 'storage/cache'), exist_ok=True)
with open(os.path.join(ROOT, 'storage/cache/flutter_map.json'), 'w', encoding='utf-8') as f:
    json.dump(out, f, ensure_ascii=False, indent=2)
print(f"OK: {out['files']} files, {out['classes_count']} classes, {out['tests_count']} tests, "
      f"{out['covered_classes_count']} covered ({len(uncovered)} uncovered), {len(route_to_classes)} api routes, "
      f"{len(api_dups)} api dups")
