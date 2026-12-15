"""Index roadmap requirements without mistaking aspirations for shipped features."""
import argparse
import hashlib
import json
import re
import unicodedata
from pathlib import Path
from collections import Counter

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ['EXPANSION', 'SOCIAL_UNIVERSE', 'NEXT_GEN', 'EVOLUTION', 'ASCENSION', 'ETERNITY', 'NEXUS']


STATUSES = {'planned', 'in development', 'partially implemented', 'implemented',
            'locally verified', 'live verified', 'blocked', 'production ready'}


def normalize(text):
    return re.sub(r'[^\w]+', ' ', unicodedata.normalize('NFKC', text).casefold()).strip()


def alias_key(text):
    text = re.sub(r'^(?:phase\s+)?\d+(?:\.\d+)*[.\s—–:-]*', '', text, flags=re.I)
    return normalize(re.split(r'\s+[—–]\s+', text, maxsplit=1)[0])


def families(root=ROOT):
    data = json.loads((root / 'tools/feature_families.json').read_text(encoding='utf-8'))
    if data['schema'] != 1:
        raise ValueError('Unsupported family schema')
    aliases, ids = {}, set()
    for family in data['families']:
        if family['id'] in ids or family['status'] not in STATUSES:
            raise ValueError('Duplicate family or unsupported status')
        ids.add(family['id'])
        if not family['scope'] or not family['evidence']:
            raise ValueError('Explicit scope and evidence required')
        for evidence in family['evidence']:
            target = (root / evidence).resolve()
            if not target.is_relative_to(root.resolve()) or not target.is_file():
                raise ValueError(f'Missing or unsafe evidence path: {evidence}')
        if family['status'] in {'locally verified', 'live verified', 'production ready'} and not any('/test' in p for p in family['evidence']):
            raise ValueError('Verified status requires explicit test evidence')
        for alias in family['aliases']:
            key = alias_key(alias)
            if key in aliases and aliases[key]['id'] != family['id']:
                raise ValueError(f'Ambiguous alias: {alias}')
            aliases[key] = family
    return data['families'], aliases


def build(root=ROOT):
    _, aliases = families(root)
    entries = {}
    for source in SOURCES:
        path = f'docs/{source}_BRIEF.md'
        section = ''
        for line, raw in enumerate((root / path).read_text(encoding='utf-8-sig').splitlines(), 1):
            if not raw.strip() or re.fullmatch(r'\s*[-*_]{3,}\s*', raw):
                continue
            heading = re.match(r'^(#{1,6})\s+(.+)', raw)
            bullet = re.match(r'^\s*(?:[-*]|\d+[.)])\s+(.+)', raw)
            if heading:
                section = heading[2]
            text = bullet[1] if bullet else heading[2] if heading else raw.strip()
            family = aliases.get(alias_key(text))
            key = f"family:{family['id']}" if family else normalize(text)
            entry = entries.setdefault(key, {
                'id': hashlib.sha256(key.encode()).hexdigest()[:12],
                'requirement': family['name'] if family else text,
                'family': family['id'] if family else None,
                'status': family['status'] if family else 'planned',
                'scope': family['scope'] if family else 'Individual requirement/evidence review remains open; no delivery is inferred from source wording.',
                'evidence': family['evidence'] if family else [],
                'sources': [],
            })
            entry['sources'].append({'file': path, 'line': line, 'section': section,
                                     'kind': 'bullet' if bullet else 'heading' if heading else 'paragraph',
                                     'wording': text})
    return sorted(entries.values(), key=lambda e: e['id'])


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    entries = build()
    reviewed, _ = families()
    payload = json.dumps({'schema': 2, 'statuses': sorted(STATUSES),
                          'deduplication': 'Exact normalized text plus explicitly reviewed umbrella aliases; original wording/context retained.',
                          'families': reviewed, 'requirements': entries}, ensure_ascii=False, indent=2) + '\n'
    rows = ['# Master feature registry', '',
            'Updated for Nexus. All seven briefs are indexed, including headings, bullets, numbered rules and prose. Counts describe source coverage, never product quality or completion.', '',
            '**Statuses:** planned; in development; partially implemented; implemented; locally verified; live verified; blocked; production ready. Verification applies only to the bounded scope and cited evidence. No live-verified or production-ready status is claimed.', '',
            'Semantic reconciliation uses the reviewed [family manifest](../tools/feature_families.json). Companion/Muse, Camera/Lens/Vision, World/Dreamscape/Multiverse/Sanctuary, Play/Gameverse, Atmosphere/Aura, AI/Intelligence, Cinema/Motion and Creator OS/FITORA OS share umbrella boundaries. Original wording and locations are retained. Narrower subfeatures remain separate and are not delivered merely because their umbrella is partially implemented.', '',
            'Unmapped entries remain planned pending individual review. Policies and ambitions are indexed alongside features. Full automated semantic reconciliation is not claimed. The original seven briefs remain authoritative.', '',
            'Evidence and dependencies: [Nexus tracker](NEXUS_TRACKER.md), [Nexus architecture](NEXUS_ARCHITECTURE.md), [Eternity tracker](ETERNITY_TRACKER.md), [acceptance](ETERNITY_ACCEPTANCE_CRITERIA.md), [Ascension](ASCENSION_TRACKER.md), [Evolution](EVOLUTION_TRACKER.md), [NEXT GEN](NEXT_GEN_TRACKER.md), [Social Universe](SOCIAL_UNIVERSE_TRACKER.md) and [Expansion](EXPANSION_TRACKER.md).', '',
            '## Reviewed capability families', '', '| Family | Status | Bounded scope / evidence |', '|---|---|---|']
    for family in reviewed:
        evidence = ', '.join(f'[{p}](../{p})' for p in family['evidence'])
        rows.append(f"| {family['name']} | {family['status']} | {family['scope']} {evidence} |")
    counts = Counter(e['status'] for e in entries)
    rows += ['', '## Requirement index', '',
             f"{len(entries)} consolidated entries; {sum(len(e['sources']) for e in entries)} source occurrences. " + '; '.join(f'{key}: {counts[key]}' for key in sorted(counts)) + '.', '',
             'Full original wording/contexts: [machine-readable registry](master_feature_registry.json). Regenerate with `python tools/build_feature_registry.py`; CI verifies deterministic output and evidence paths.', '',
             '| ID | Requirement / family | Status | Sources |', '|---|---|---|---|']
    for entry in entries:
        label = entry['requirement'].replace('|', '\\|')
        links = ', '.join(f"[{s['file'].split('/')[-1]}:{s['line']}](https://github.com/abhinavhq/FITORA/blob/main/{s['file']}#L{s['line']})" for s in entry['sources'])
        rows.append(f"| {entry['id']} | {label} | {entry['status']} | {links} |")
    outputs = {'docs/master_feature_registry.json': payload,
               'docs/MASTER_FEATURE_REGISTRY.md': '\n'.join(rows) + '\n'}
    for relative, content in outputs.items():
        path = ROOT / relative
        if args.check:
            if not path.exists() or path.read_text(encoding='utf-8') != content:
                raise SystemExit(f'Regenerate {relative}: python tools/build_feature_registry.py')
        else:
            path.write_text(content, encoding='utf-8')


if __name__ == '__main__':
    main()
