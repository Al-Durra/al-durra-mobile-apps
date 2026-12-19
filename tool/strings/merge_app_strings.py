"""Merges app-only copy (the `app` namespace) into an app's translations.

    python3 tool/strings/merge_app_strings.py client tool/strings/client_app.json

The source file holds {"en": {...}, "ar": {...}}; keys are deep-merged under `app`,
so `web`, `ui` and `errors` are untouched. Run tool/l10n_check.dart after.
"""
import json, sys, os

app, source = sys.argv[1], sys.argv[2]
root = os.path.join(os.path.dirname(__file__), '..', '..', 'apps', app, 'assets', 'translations')
strings = json.load(open(source))

def merge(dst, src):
    for k, v in src.items():
        if isinstance(v, dict):
            dst[k] = merge(dst.get(k, {}) if isinstance(dst.get(k), dict) else {}, v)
        else:
            dst[k] = v
    return dst

for loc in ('en', 'ar'):
    path = os.path.join(root, f'{loc}.json')
    data = json.load(open(path))
    data['app'] = merge(data.get('app', {}), strings[loc])
    with open(path, 'w') as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
        f.write('\n')
print('merged', source, '→', app)
