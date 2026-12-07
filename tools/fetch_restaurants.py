#!/usr/bin/env python3
"""Baja restaurantes de Foursquare por zona y los guarda en app/restaurants.json.

La clave se lee de ../.env (FOURSQUARE_API_KEY) y NUNCA se imprime.
El resultado NO se sube a GitHub (está en .gitignore): no está comprobado que
las condiciones de Foursquare permitan publicar sus datos.
Uso: python3 tools/fetch_restaurants.py
"""
import json, os, sys, time, urllib.parse, urllib.request, urllib.error

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
key = ''
for l in open(os.path.join(ROOT, '.env'), encoding='utf-8'):
    if l.startswith('FOURSQUARE_API_KEY='):
        key = l.split('=', 1)[1].strip().strip('"\'')
if not key:
    sys.exit('Falta FOURSQUARE_API_KEY en .env')

ZONES = {
    'Madrid/Centro': (40.4168, -3.7038), 'Madrid/Chamberí': (40.4340, -3.7040),
    'Madrid/Malasaña': (40.4256, -3.7036), 'Madrid/Salamanca': (40.4300, -3.6830),
    'Madrid/Lavapiés': (40.4086, -3.7000),
    'Barcelona': (41.3874, 2.1686), 'Valencia': (39.4699, -0.3763), 'Sevilla': (37.3891, -5.9845),
}
out = {}
for zone, (lat, lon) in ZONES.items():
    q = {'ll': f'{lat},{lon}', 'radius': '1200', 'categories': '13065', 'limit': '50',
         'fields': 'fsq_place_id,name,categories,location,website,tel,distance'}
    req = urllib.request.Request('https://places-api.foursquare.com/places/search?' + urllib.parse.urlencode(q),
        headers={'Authorization': 'Bearer ' + key, 'Accept': 'application/json',
                 'X-Places-Api-Version': '2025-06-17', 'User-Agent': 'quedamos-prototype/0.1'})
    try:
        res = json.load(urllib.request.urlopen(req, timeout=30)).get('results', [])
    except urllib.error.HTTPError as e:
        sys.exit(f'{zone}: HTTP {e.code}')
    out[zone] = [{
        'n': p['name'],
        'c': [c.get('short_name') or c.get('name') for c in p.get('categories', [])][:2],
        'a': (p.get('location') or {}).get('address', ''),
        'w': p.get('website', ''), 't': p.get('tel', ''),
        'd': p.get('distance', 0),
    } for p in res if p.get('name')]
    print(zone, len(out[zone]))
    time.sleep(0.5)
json.dump(out, open(os.path.join(ROOT, 'app', 'restaurants.json'), 'w', encoding='utf-8'),
          ensure_ascii=False, separators=(',', ':'))
print('Guardado app/restaurants.json')
