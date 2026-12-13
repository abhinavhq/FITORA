import importlib.util
from pathlib import Path


def test_registry_preserves_all_sources_and_deterministic_ids():
    root = Path(__file__).resolve().parents[2]
    spec = importlib.util.spec_from_file_location('feature_registry', root / 'tools/build_feature_registry.py')
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    entries = module.build(root)
    assert entries == module.build(root)
    assert len({entry['id'] for entry in entries}) == len(entries)
    assert {source['file'] for entry in entries for source in entry['sources']} == {
        f'docs/{name}_BRIEF.md' for name in module.SOURCES
    }
    assert all(entry['status'] == 'planned' for entry in entries)
    for entry in entries:
        for source in entry['sources']:
            lines = (root / source['file']).read_text(encoding='utf-8-sig').splitlines()
            assert lines[source['line'] - 1].strip()
