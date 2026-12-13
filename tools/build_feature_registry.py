"""Index roadmap requirements without mistaking aspirations for shipped features."""
import argparse
import hashlib
import json
import re
import unicodedata
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ['EXPANSION', 'SOCIAL_UNIVERSE', 'NEXT_GEN', 'EVOLUTION', 'ASCENSION']


def build(root=ROOT):
    entries = {}
    for source in SOURCES:
        path = f'docs/{source}_BRIEF.md'
        section = ''
        for line, raw in enumerate((root / path).read_text(encoding='utf-8-sig').splitlines(), 1):
            heading = re.match(r'^(#{1,6})\s+(.+)', raw)
            bullet = re.match(r'^\s*(?:[-*]|\d+[.)])\s+(.+)', raw)
            if heading:
                section = heading[2]
            if not bullet and not heading:
                continue
            text = bullet[1] if bullet else heading[2]
            key = unicodedata.normalize('NFKC', text).casefold()
            key = re.sub(r'[^\w]+', ' ', key).strip()
            entry = entries.setdefault(key, {
                'id': hashlib.sha256(key.encode()).hexdigest()[:12],
                'requirement': text, 'status': 'planned',
                'scope': 'Requires individual implementation/evidence review; this broad requirement is not certified complete.',
                'sources': [],
            })
            entry['sources'].append({'file': path, 'line': line, 'section': section,
                                     'kind': 'bullet' if bullet else 'heading'})
    return sorted(entries.values(), key=lambda e: e['id'])


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    entries = build()
    payload = json.dumps({'schema': 1, 'deduplication': 'Exact normalized wording only; semantic overlap requires review.',
                          'requirements': entries}, ensure_ascii=False, indent=2) + '\n'
    rows = ['# Master feature registry', '',
            'All five briefs are indexed, including repeated requirement occurrences. Exact normalized wording is consolidated; semantic similarities remain separate for review. Headings include policy, architecture and ambitions as well as features. Counts are coverage of source text, not a completion score.', '',
            'Statuses: **verified** = bounded behavior with passing tests; **implemented** = code exists with validation pending; **partially implemented** = limited subset exists; **planned** = individual requirement review/implementation remains; **blocked** = a named external prerequisite prevents verification.', '',
            'The source index conservatively starts at planned. Existing capabilities and tested subsets are recorded below rather than marking a broad future requirement complete. See [Ascension tracker](ASCENSION_TRACKER.md), [Evolution tracker](EVOLUTION_TRACKER.md), [NEXT GEN tracker](NEXT_GEN_TRACKER.md) and [Social Universe tracker](SOCIAL_UNIVERSE_TRACKER.md) for evidence and dependencies.', '',
            '| Capability | Status | Scope / evidence |', '|---|---|---|',
            '| Style Signature editor | verified | Local preset geometry, explicit Apply, transparent rendering, SVG escaping and export callback: `mobile/test/style_signature_test.dart` |',
            '| FITORA Identity | partially implemented | Local Signature/Profile only; Passport, Aura, constellation, public identity and portfolios remain planned |',
            '| Magazine | partially implemented | Local editable editions, PNG/PDF/JSON; `mobile/test/magazine_test.dart`; cloud publication/collaboration remain planned |',
            '| Digital Closet Twin | partially implemented | Tested 2D organization of real wardrobe records; `mobile/test/closet_test.dart`; immersive rendering remains planned |',
            '| Production release | blocked | Live two-account Supabase/RLS evidence, credentials, signing, physical devices and store review remain required |',
            '| Genuine virtual try-on / AR / VR | blocked | Licensed assets, evaluated models, native integration and compatible physical-device validation required |',
            '| Public social / commerce / professional CAD | planned | No production feed, messaging, payments, marketplace or manufacturing-grade CAD is claimed |', '',
            f'## Source index ({len(entries)} unique normalized entries)', '',
            'Full provenance and contexts: [machine-readable registry](master_feature_registry.json). Every Markdown bullet and heading is indexed; prose remains preserved in the linked original briefs. Semantic reconciliation and per-entry evidence review remain open.', '',
            '| ID | Requirement | Status | Sources |', '|---|---|---|---|']
    for e in entries:
        label = e['requirement'].replace('|', '\\|')
        links = ', '.join(f"[{s['file'].split('/')[-1]}:{s['line']}](https://github.com/abhinavhq/FITORA/blob/main/{s['file']}#L{s['line']})" for s in e['sources'])
        rows.append(f"| {e['id']} | {label} | {e['status']} | {links} |")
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
