import importlib.util
import json
from pathlib import Path
import pytest


def registry_module():
    root = Path(__file__).resolve().parents[2]
    spec = importlib.util.spec_from_file_location('feature_registry', root / 'tools/build_feature_registry.py')
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def test_registry_preserves_all_sources_and_deterministic_ids():
    root = Path(__file__).resolve().parents[2]
    module = registry_module()
    entries = module.build(root)
    assert entries == module.build(root)
    assert len({entry['id'] for entry in entries}) == len(entries)
    assert {source['file'] for entry in entries for source in entry['sources']} == {
        f'docs/{name}_BRIEF.md' for name in module.SOURCES
    }
    assert all(entry['status'] in module.STATUSES for entry in entries)
    assert any(entry['status'] == 'locally verified' for entry in entries)
    assert all(entry['status'] not in {'live verified', 'production ready'} for entry in entries)
    occurrences = {(s['file'], s['line']) for entry in entries for s in entry['sources']}
    for name in module.SOURCES:
        path = f'docs/{name}_BRIEF.md'
        for number, raw in enumerate((root / path).read_text(encoding='utf-8-sig').splitlines(), 1):
            if raw.strip() and not module.re.fullmatch(r'\s*[-*_]{3,}\s*', raw):
                assert (path, number) in occurrences
    for entry in entries:
        for source in entry['sources']:
            lines = (root / source['file']).read_text(encoding='utf-8-sig').splitlines()
            assert lines[source['line'] - 1].strip()
            assert source['wording']


def test_reviewed_semantic_aliases_consolidate_umbrellas_without_merging_subfeatures():
    module = registry_module()
    entries = module.build()
    vision = next(e for e in entries if e['family'] == 'vision')
    assert any('Camera' in s['wording'] for s in vision['sources'])
    assert any('Vision' in s['wording'] for s in vision['sources'])
    assert vision['status'] == 'partially implemented'
    assert any(e['family'] is None and 'Image segmentation' in e['requirement'] and e['status'] == 'planned' for e in entries)
    assert module.alias_key('10.2 FITORA Vision — Intelligent fashion camera') == module.alias_key('FITORA Vision')


@pytest.mark.parametrize('invalid', ['ambiguous', 'missing', 'verified_without_tests', 'unknown_status'])
def test_family_manifest_rejects_unsupported_claims_and_unsafe_evidence(tmp_path, invalid):
    module = registry_module()
    (tmp_path / 'tools').mkdir()
    (tmp_path / 'evidence.md').write_text('bounded scope', encoding='utf-8')
    family = {'id': 'one', 'name': 'One', 'aliases': ['One'], 'scope': 'bounded',
              'status': 'planned', 'evidence': ['evidence.md']}
    families = [family]
    if invalid == 'ambiguous':
        families.append({**family, 'id': 'two'})
    elif invalid == 'missing':
        family['evidence'] = ['../outside.md']
    elif invalid == 'verified_without_tests':
        family['status'] = 'locally verified'
    else:
        family['status'] = '100/100'
    (tmp_path / 'tools/feature_families.json').write_text(json.dumps({'schema': 1, 'families': families}), encoding='utf-8')
    with pytest.raises(ValueError):
        module.families(tmp_path)
