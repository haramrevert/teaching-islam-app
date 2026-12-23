"""Build assets/content/checks/<lesson>.json from a readable spec, resolving each
question's reference to the block / position / source index that holds the quote."""
import json, re, sys, os
REPO = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')

def resolve(lesson, ref):
    if ref is None: return None
    b = lesson['blocks'][ref['block']]
    out = {'block': ref['block']}
    if b['type'] == 'positions':
        for pi, p in enumerate(b['positions']):
            names = [g.get('madhab') or g.get('aqeedah') or g.get('label') or g.get('tradition') for g in p['heldBy']]
            if ref['who'] in names:
                out['position'] = pi
                ev = p.get('evidence', [])
                for si, e in enumerate(ev):
                    if ref.get('find', '') in (e.get('quote', '') + e.get('quoteTranslation', '')):
                        out['source'] = si; return out, e
                raise SystemExit(f"no evidence matching {ref} in {lesson['id']}")
        raise SystemExit(f"no position {ref['who']} in {lesson['id']}")
    for si, e in enumerate(b.get('sources', [])):
        if ref.get('find', '') in (e.get('quote', '') + e.get('quoteTranslation', '')):
            out['source'] = si; return out, e
    raise SystemExit(f"no source matching {ref} in {lesson['id']} block {ref['block']}")

def questions_of(lessons):
    """A lesson's questions from every spec file: a later batch can add to an earlier one."""
    out = {lid: [] for lid in lessons}
    folder = f'{REPO}/tool/check_specs'
    for name in sorted(os.listdir(folder), key=lambda n: int(re.sub(r'\D', '', n) or 0)):
        if not name.endswith('.json'): continue
        for lid, qs in json.load(open(f'{folder}/{name}')).items():
            if lid in out: out[lid] += qs
    for lid, qs in out.items():
        ids = [q['id'] for q in qs]
        if len(set(ids)) != len(ids): raise SystemExit(f'an id is used twice in {lid}')
    return out

def build(spec_path):
    for lid, qs in questions_of(json.load(open(spec_path))).items():
        lesson = json.load(open(f'{REPO}/assets/content/lessons/{lid}.json'))
        out = []
        for q in qs:
            ans = [q['options'].index(a) for a in q['answers']]
            item = {'id': q['id'], 'prompt': q['prompt'], 'options': q['options'], 'answers': ans}
            if len(ans) > 1: item['multiple'] = True
            item['explain'] = q['explain']
            r = resolve(lesson, q.get('ref'))
            if r:
                item['ref'], e = r
                # Kept so the app's test can tell if a later lesson edit moved the quote.
                if q['ref'].get('find'): item['ref']['find'] = q['ref']['find']
                print(f"[{lid} {q['id']}] {e.get('quoteTranslation','')[:150]}")
            out.append(item)
        path = f'{REPO}/assets/content/checks/{lid}.json'
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, 'w') as f:
            json.dump({'lesson': lid, 'questions': out}, f, ensure_ascii=False, indent=2)
            f.write('\n')

if __name__ == '__main__':
    for p in sys.argv[1:]: build(p)
