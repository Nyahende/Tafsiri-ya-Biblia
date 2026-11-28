#!/usr/bin/env python3
"""Audit and prepare hymn MP3s without changing the source recordings."""
import argparse
import csv
import hashlib
import json
import re
import shutil
import subprocess
import sys
import unicodedata
from collections import Counter
from pathlib import Path


def norm(value):
    value = unicodedata.normalize('NFKD', value).casefold()
    return ' '.join(re.findall(r'[^\W_]+', value, flags=re.UNICODE))


def sha256(path):
    h = hashlib.sha256()
    with path.open('rb') as f:
        for block in iter(lambda: f.read(1024 * 1024), b''):
            h.update(block)
    return h.hexdigest()


def probe(path):
    result = subprocess.run(['ffprobe', '-v', 'error', '-show_entries',
                             'stream=codec_type,codec_name:format=duration',
                             '-of', 'json', str(path)], capture_output=True,
                            text=True, timeout=60, check=True)
    data = json.loads(result.stdout)
    if not any(s.get('codec_type') == 'audio' and s.get('codec_name') == 'mp3'
               for s in data.get('streams', [])):
        raise ValueError('No MP3 audio stream')
    duration = round(float(data['format']['duration']) * 1000)
    if duration <= 0 or path.stat().st_size < 1024:
        raise ValueError('Invalid duration or file size')
    return duration


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--source', required=True, type=Path)
    p.add_argument('--hymns', type=Path, default=Path('assets/data/tenzi.json'))
    p.add_argument('--output', required=True, type=Path)
    p.add_argument('--prepare', action='store_true', help='Copy files and generate manifest after reviewing audit')
    p.add_argument('--accept-title-variants', action='store_true', help='Use only after manually checking all REVIEW rows')
    args = p.parse_args()
    source, output = args.source.resolve(), args.output.resolve()
    if not source.is_dir() or not args.hymns.is_file():
        p.error('Source directory or hymn JSON does not exist')
    if output == source or source in output.parents or output in source.parents:
        p.error('Source and output must be separate directories')
    if not shutil.which('ffprobe'):
        p.error('ffprobe not found in PATH')
    raw = json.loads(args.hymns.read_text(encoding='utf-8-sig'))['hymns']
    hymns = {int(h['number']): h['title'] for h in raw}
    if len(hymns) != len(raw) or any(n < 1 for n in hymns):
        p.error('Invalid or duplicate hymn numbers in tenzi.json')
    files = sorted(f for f in source.iterdir() if f.is_file() and f.suffix.lower() == '.mp3')
    if not files:
        p.error('No MP3 files found')
    rows = []
    for f in files:
        row = dict(filename=f.name, number='', filename_title='', app_title='', bytes=f.stat().st_size,
                   duration_ms='', sha256='', status='OK', reason='')
        issues, reviews = [], []
        m = re.match(r'^\s*(\d+)\s*-\s*(.+)$', f.stem)
        if not m:
            issues.append('Missing leading hymn number and title')
        else:
            number = int(m.group(1)); row['number'] = number
            title = re.sub(r'\s*\([^)]*\)\s*$', '', m.group(2)).strip()
            row['filename_title'] = title
            secondary = re.search(r'\(\s*tenzi\s+namba\s+(\d+)\s*\)', f.stem, re.I)
            if secondary and int(secondary.group(1)) != number:
                issues.append('Conflicting hymn numbers')
            if number not in hymns:
                issues.append('Number not in app catalogue')
            else:
                row['app_title'] = hymns[number]
                if norm(title) != norm(hymns[number]):
                    reviews.append('Title differs from app catalogue; verify assignment')
        try:
            row['duration_ms'] = probe(f)
            row['sha256'] = sha256(f)
        except (OSError, ValueError, KeyError, subprocess.SubprocessError) as e:
            issues.append(f'Audio validation failed: {e}')
        row['status'] = 'ERROR' if issues else 'REVIEW' if reviews else 'OK'
        row['reason'] = '; '.join(issues + reviews)
        rows.append(row)
    numbers = Counter(r['number'] for r in rows if r['number'] != '')
    hashes = Counter(r['sha256'] for r in rows if r['sha256'])
    for r in rows:
        problems = []
        if r['number'] != '' and numbers[r['number']] > 1:
            problems.append('Duplicate hymn number')
        if r['sha256'] and hashes[r['sha256']] > 1:
            problems.append('Duplicate audio content')
        if problems:
            r['status'] = 'ERROR'
            r['reason'] = '; '.join(filter(None, [r['reason'], *problems]))
    output.mkdir(parents=True, exist_ok=True)
    report = output / 'preparation_report.csv'
    with report.open('w', encoding='utf-8-sig', newline='') as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0])); w.writeheader(); w.writerows(rows)
    counts = Counter(r['status'] for r in rows)
    print(f'App hymns: {len(hymns)}\nMP3 files: {len(files)}\nExact title matches: {counts["OK"]}\nTitle reviews: {counts["REVIEW"]}\nErrors: {counts["ERROR"]}')
    for r in rows:
        if r['status'] != 'OK':
            print(f'{r["status"]}: {r["filename"]} | App title: {r["app_title"]} | {r["reason"]}')
    print(f'Report: {report}')
    if not args.prepare:
        print('Audit only. No audio copied or manifest generated.')
        return 1 if counts['ERROR'] else 0
    if counts['ERROR'] or (counts['REVIEW'] and not args.accept_title_variants):
        print('Preparation blocked: resolve errors and review title variants first.', file=sys.stderr)
        return 1
    manifest_path = output / 'tenzi_audio_manifest.json'
    audio_dir = output / 'v1' / 'sw' / 'tenzi'
    if manifest_path.exists() or audio_dir.exists():
        p.error('Prepared output already exists; use a new output directory to avoid stale files')
    audio_dir.mkdir(parents=True)
    entries = []
    for r in sorted(rows, key=lambda x: x['number']):
        n = r['number']; name = f'{n:03d}.mp3'; target = audio_dir / name
        shutil.copy2(source / r['filename'], target)
        if sha256(target) != r['sha256']:
            raise RuntimeError(f'Checksum mismatch: {target}')
        entries.append(dict(number=n, path=f'v1/sw/tenzi/{name}', bytes=r['bytes'],
                            sha256=r['sha256'], durationMs=r['duration_ms']))
    manifest = dict(schemaVersion=1, audioVersion='v1', language='sw', format='mp3',
                    expectedHymns=len(hymns), availableHymns=len(entries),
                    totalBytes=sum(e['bytes'] for e in entries), hymns=entries)
    manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
    print(f'Prepared: {len(entries)}\nMissing: {len(hymns)-len(entries)}\nManifest: {manifest_path}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
