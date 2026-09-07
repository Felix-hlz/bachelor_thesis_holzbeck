"""Retrieve the requested annual FS 14/3/1 archive, preferring Excel.

Uses Python standard library only; keeps downloaded publications unchanged.
Run with --download to retrieve files; default mode inventories the index.
"""
import argparse
import concurrent.futures
import datetime
import hashlib
import json
import re
import time
import urllib.parse
import urllib.request
from html.parser import HTMLParser
from pathlib import Path

INDEX = 'https://www.statistischebibliothek.de/mir/receive/DESerie_mods_00000135'
BASE = 'https://www.statistischebibliothek.de/mir/'
OUT = Path(__file__).resolve().parent
YEARS = set(range(1974, 2011))


class Page(HTMLParser):
    def __init__(self, html):
        super().__init__()
        self.links, self.files = [], []
        self.anchor = None
        self.feed(html)

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if tag == 'a':
            self.anchor = [a.get('href', ''), '']
        if a.get('data-deriid') and a.get('data-maindoc'):
            self.files.append((a['data-deriid'], a['data-maindoc']))

    def handle_data(self, text):
        if self.anchor is not None:
            self.anchor[1] += text

    def handle_endtag(self, tag):
        if tag == 'a' and self.anchor is not None:
            self.links.append(tuple(self.anchor))
            self.anchor = None


def fetch(url):
    if urllib.parse.urlsplit(url).hostname != 'www.statistischebibliothek.de':
        raise ValueError('Unexpected source host: ' + url)
    for attempt in range(3):
        try:
            with urllib.request.urlopen(url, timeout=60) as response:
                data = response.read()
                expected = response.headers.get('Content-Length')
                if expected and len(data) != int(expected):
                    raise ValueError('Incomplete HTTP response: ' + url)
                return data, response.headers.get('Content-Type', '')
        except Exception:
            if attempt == 2:
                raise
            time.sleep(2 * (attempt + 1))


def page(url):
    return Page(fetch(url)[0].decode('utf-8'))


def inventory():
    entries = {}
    unparsed = []
    for href, label in page(INDEX).links:
        if '/receive/DEHeft_mods_' not in href:
            continue
        label = label.strip()
        if re.fullmatch(r'\d{4}', label):
            year = int(label)
            if year in YEARS:
                if year in entries and entries[year] != href:
                    raise ValueError('Multiple issue records for ' + str(year))
                entries[year] = urllib.parse.urljoin(INDEX, href)
        else:
            unparsed.append((label, href))
    print(json.dumps({'years': sorted(entries), 'missing_years': sorted(YEARS - entries.keys()),
                      'other_issue_labels': unparsed}, ensure_ascii=False), flush=True)
    return entries


def retrieve(item):
    year, issue_url = item
    p = page(issue_url)
    candidates = []
    for derivative, filename in p.files:
        ext = Path(filename).suffix.lower()
        if ext in ('.xlsx', '.xls', '.pdf'):
            url = BASE + 'servlets/MCRFileNodeServlet/' + derivative + '/' + urllib.parse.quote(filename)
            candidates.append({'format': ext[1:], 'source_filename': filename, 'download_url': url})
    candidates = list({c['download_url']: c for c in candidates}.values())
    rank = {'xlsx': 0, 'xls': 1, 'pdf': 2}
    candidates.sort(key=lambda c: rank[c['format']])
    if not candidates:
        raise ValueError(f'No PDF or Excel file found for {year}: {issue_url}')
    chosen = candidates[0]
    if len(candidates) > 1 and candidates[1]['format'] == chosen['format']:
        raise ValueError(f'Multiple preferred-format files require review for {year}: {candidates}')
    target = OUT / f'Destatis_FS_14_3_1_{year}.{chosen["format"]}'
    if target.exists():
        data = target.read_bytes()
        content_type = 'existing local file; not overwritten'
    else:
        data, content_type = fetch(chosen['download_url'])
    signature = {'pdf': b'%PDF-', 'xlsx': b'PK', 'xls': bytes.fromhex('D0CF11E0A1B11AE1')}[chosen['format']]
    if not data.startswith(signature):
        raise ValueError(f'Unexpected file signature for {year} ({content_type})')
    if not target.exists():
        with target.open('xb') as stream:
            stream.write(data)
    result = {'year': year, 'issue_url': issue_url, 'local_filename': target.name,
              **chosen, 'bytes': len(data), 'sha256': hashlib.sha256(data).hexdigest(),
              'retrieved_utc': datetime.datetime.now(datetime.timezone.utc).isoformat(),
              'http_content_type': content_type, 'available_files': candidates}
    print(f'{year}: {chosen["format"].upper()} {len(data):,} bytes', flush=True)
    return result


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--download', action='store_true')
    args = parser.parse_args()
    entries = inventory()
    if not args.download:
        return
    records, errors = [], []
    with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
        tasks = {pool.submit(retrieve, item): item[0] for item in sorted(entries.items())}
        for task in concurrent.futures.as_completed(tasks):
            year = tasks[task]
            try:
                records.append(task.result())
            except Exception as exc:
                errors.append({'year': year, 'error': str(exc)})
                print(f'ERROR {year}: {exc}', flush=True)
    records.sort(key=lambda r: r['year'])
    manifest = {'series_url': INDEX, 'requested_years': sorted(YEARS),
                'selection_rule': 'Prefer XLSX, then XLS, otherwise PDF; preserve original file bytes.',
                'downloaded': records, 'missing_from_index': sorted(YEARS - entries.keys()), 'errors': errors}
    manifest_path = OUT / 'download_manifest.json'
    if manifest_path.exists():
        manifest_path = OUT / ('download_manifest_' + datetime.datetime.now().strftime('%Y%m%d_%H%M%S') + '.json')
    with manifest_path.open('x', encoding='utf-8') as stream:
        json.dump(manifest, stream, indent=2, ensure_ascii=False)
        stream.write('\n')
    print('SUMMARY ' + json.dumps({'downloaded': len(records), 'missing_from_index': manifest['missing_from_index'],
                                  'errors': errors, 'manifest': str(manifest_path)}), flush=True)
    if errors or manifest['missing_from_index']:
        raise SystemExit(2)


if __name__ == '__main__':
    main()
