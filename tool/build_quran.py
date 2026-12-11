"""Build assets/quran/ from the Quranic Arabic Corpus morphology file (v0.4, GPL).
Writes roots.json (every root: its forms with counts and every occurrence) and
verses.tsv (the text of every verse, rebuilt from the corpus' word segments)."""
import collections, json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from translit import translit

SRC = sys.argv[1]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'quran')
ROOT_T = {'ء':'ʾ','أ':'ʾ','إ':'ʾ','ؤ':'ʾ','ئ':'ʾ','ا':'ā','ب':'b','ت':'t','ث':'th','ج':'j','ح':'ḥ','خ':'kh',
          'د':'d','ذ':'dh','ر':'r','ز':'z','س':'s','ش':'sh','ص':'ṣ','ض':'ḍ','ط':'ṭ','ظ':'ẓ','ع':'ʿ','غ':'gh',
          'ف':'f','ق':'q','ك':'k','ل':'l','م':'m','ن':'n','ه':'h','و':'w','ي':'y'}
MEANINGS = {
 'عدل':'be just, be equal; balance','عمل':'do, work, act','عقد':'tie, knot, bind','أثر':'trace, track; hand down',
 'بطن':'belly; be inside, be hidden','كيف':'how (in what way)','حدث':'happen, be new; tell, narrate',
 'حوط':'surround, encompass; guard','جهد':'strive, exert oneself','أله':'god, deity; worship',
 'أمم':'go before, lead; aim at; mother; community','عصم':'hold back, protect','سند':'lean on, prop up',
 'حيض':'menstruate','حسن':'be good, be beautiful','جمع':'gather, bring together','كفر':'cover; be ungrateful; disbelieve',
 'كلم':'speak; word','خلف':'come after, succeed; differ','ذهب':'go; gold','حرم':'forbid; be sacred, inviolable',
 'رجع':'return','رسل':'send','متع':'enjoy; goods, provision','عزل':'set apart, withdraw','نقض':'undo, break',
 'قضي':'decide, judge; complete','قصر':'be short, shorten; fall short','قرأ':'read, recite','قيس':'measure one thing by another',
 'رأي':'see; view, opinion','صحب':'accompany, keep company','صلو':'pray; blessing','صوم':'abstain; fast',
 'شهد':'witness, be present, testify','شيع':'follow; spread; faction','سنن':'way, custom, precedent',
 'فسر':'explain, make clear','فوض':'entrust, hand over','قلد':'put on a collar; follow','وحد':'be one, be alone',
 'يمم':'aim at, intend; sea','ولي':'be near; befriend, protect; be in charge','وضأ':'be clean, be bright',
 'زول':'cease, move away','طهر':'be clean, be pure',
}

words = collections.OrderedDict()
for line in open(SRC, encoding='utf8'):
    p = line.rstrip('\n').split('\t')
    if len(p) < 4 or not p[0][:1].isdigit():
        continue
    s, a, w, _ = map(int, p[0].split(':'))
    words.setdefault((s, a, w), []).append(p)

roots = collections.defaultdict(lambda: {'forms': collections.Counter(), 'occ': []})
verses = collections.defaultdict(list)
for (s, a, w), segs in words.items():
    verses[(s, a)].append(''.join(x[1] for x in segs))
    for x in segs:
        m = re.search(r'ROOT:([^|]+)', x[3])
        if m:
            lem = re.search(r'LEM:([^|]+)', x[3])
            r = roots[m.group(1)]
            r['forms'][lem.group(1) if lem else '?'] += 1
            r['occ'].append(f'{s}:{a}:{w}')
            break

out = {}
for root, r in sorted(roots.items()):
    entry = {
        't': '-'.join(ROOT_T.get(c, c) for c in root),
        'forms': [[l, translit(l), n] for l, n in r['forms'].most_common()],
        'occ': ' '.join(r['occ']),
    }
    if root in MEANINGS:
        entry['m'] = MEANINGS[root]
    out[root] = entry
# Roots of lesson terms that never occur in the Quran still get their meaning.
for root, meaning in MEANINGS.items():
    if root not in out:
        out[root] = {'t': '-'.join(ROOT_T.get(c, c) for c in root), 'forms': [], 'occ': '', 'm': meaning}

meta = {
    'source': 'Quranic Arabic Corpus, morphology version 0.4 (Kais Dukes, University of Leeds), '
              'GNU General Public License. https://corpus.quran.com',
    'note': 'Built by tool/build_quran.py. Transliteration of forms is generated; '
            'root meanings are general senses written for the app.',
    'words': len(words),
}
with open(f'{OUT}/roots.json', 'w', encoding='utf8') as f:
    json.dump({**meta, 'roots': out}, f, ensure_ascii=False, separators=(',', ':'))
with open(f'{OUT}/verses.tsv', 'w', encoding='utf8') as f:
    for (s, a), ws in sorted(verses.items()):
        f.write(f'{s}\t{a}\t{" ".join(ws)}\n')
print(len(words), 'words', len(out), 'roots', len(verses), 'verses')
