#!/usr/bin/env python3
"""Finds the rules of recitation (tajweed) in the Quran text and writes assets/quran/tajweed.txt.

    python3 tool/build_tajweed.py           # write the file
    python3 tool/build_tajweed.py --check   # fail if the file is not what this script makes

The reading is Hafs from Asim. Each verse is read in one breath, with a stop at its end.
A rule is worked out from the letters and vowels. The hints that printed copies add (the
small mim, the long-vowel sign, the sign on a clear n or m) are then used as a second
opinion: the script stops if they disagree. A letter on which the reciters themselves allow
two readings is left out.

One line for each verse: sura|verse|marks. A mark is the rule's letter (RULES below), where
it starts in the verse's text and, after a dot, how many characters it covers if not 2.
"""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEXT = f'{ROOT}/assets/quran/mushaf/tanzil-uthmani.txt'
OUT = f'{ROOT}/assets/quran/tajweed.txt'

RULES = {
    'izhar': 'z', 'idgham-ghunna': 'g', 'idgham': 'd', 'iqlab': 'b', 'ikhfa': 'k',
    'mim-ikhfa': 'K', 'mim-idgham': 'G', 'mim-izhar': 'Z',
    'ghunna': 'n', 'qalqala': 'q', 'idgham-letters': 'D',
    'madd-muttasil': 'c', 'madd-munfasil': 's', 'madd-lazim': 'l',
    'madd-arid': 'a', 'madd-lin': 'i',
    'lam-heavy': 'L', 'lam-light': 'j', 'ra-heavy': 'R', 'ra-light': 'r',
}

FATHA, DAMMA, KASRA, SHADDA, SUKUN = '\u064e', '\u064f', '\u0650', '\u0651', '\u0652'
TANWIN = {'\u064b': FATHA, '\u064c': DAMMA, '\u064d': KASRA}
MADDAH, HAMZA_ABOVE, DAGGER, TATWEEL, WASLA = '\u0653', '\u0654', '\u0670', '\u0640', '\u0671'
SILENT, SILENT_JOINED, MIM_SIGNS, SAKT = '\u06df', '\u06e0', '\u06e2\u06ed', '\u06dc'
SMALL_WAW, SMALL_YA, HIGH_YA, HIGH_NUN = '\u06e5', '\u06e6', '\u06e7', '\u06e8'
IMALA, EASED = '\u06ea', '\u06ec'
PAUSES = set('\u06d6\u06d7\u06d8\u06d9\u06da\u06db\u06dc\u06de\u06e9')
MARKS = set('\u064b\u064c\u064d\u064e\u064f\u0650\u0651\u0652\u0653\u0654\u0670'
            '\u06df\u06e0\u06e2\u06ed\u06dc\u06e3\u06ea\u06eb\u06ec')
HAMZA = 'ءأإؤئ'

THROAT = set('ءهعحغخ')
IKHFA = set('تثجدذزسشصضطظفقك')
QALQALA = set('قطبجد')
HIGH = set('خصضغطقظ')
# The names of the letters that open 29 suras. Only their long vowels are marked.
OPENERS = {'الم', 'المص', 'الر', 'المر', 'كهيعص', 'طه', 'طسم', 'طس', 'يس', 'ص', 'حم', 'عسق', 'ق', 'ن'}


class Letter:
    def __init__(self, base, start, word):
        self.base, self.start, self.end, self.word = base, start, start + 1, word
        self.marks = ''
        self.long = None  # the vowel it lengthens, if it is a long vowel

    def __getattr__(self, name):
        raise AttributeError(name)

    @property
    def vowel(self):
        return next((c for c in self.marks if c in (FATHA, DAMMA, KASRA)), None)

    @property
    def tanwin(self):
        return next((TANWIN[c] for c in self.marks if c in TANWIN), None)

    def has(self, mark):
        return mark in self.marks

    @property
    def still(self):
        """No vowel of its own, and not doubled."""
        return not (self.vowel or self.tanwin or self.has(SHADDA) or self.long)


def letters_of(text):
    out, word, i = [], 0, 0
    sakt_after = set()
    while i < len(text):
        c = text[i]
        if c == ' ':
            word += 1
        elif c in PAUSES and (i == 0 or text[i - 1] == ' '):
            word -= 1  # a sign between two words, not a word
            if c == SAKT:
                sakt_after.add(word)
            if i == 0:
                word = -1
        elif c in PAUSES and c != SAKT:
            pass  # a pause sign written on the end of a word
        elif c == TATWEEL:
            nxt = text[i + 1]
            if nxt == HAMZA_ABOVE:
                out.append(Letter('ء', i, word))
            elif nxt == DAGGER:
                out.append(Letter('ا', i, word))
            elif nxt in (HIGH_YA, HIGH_NUN):
                out.append(Letter('ي' if nxt == HIGH_YA else 'ن', i, word))
                out[-1].end += 1
                i += 1
            elif nxt in MARKS:
                # A vowel on a bare line belongs to the hamza or small letter after it.
                out.append(Letter('?', i, word))
            else:
                out[-1].end += 1
        elif c in MARKS:
            last = out[-1]
            if c == DAGGER and last.base in 'وىي' and not last.vowel and not last.has(SHADDA):
                last.base = 'ا'  # written as waw or ya, said as a long a
            elif c == DAGGER and last.base != 'ا':
                # A small alif right above a letter: the mark covers that letter too.
                out.append(Letter('ا', last.start, word))
                out[-1].end = i + 1
                i += 1
                continue
            elif c == HAMZA_ABOVE:
                last.base = 'ء'
            last.marks += c
            last.end = i + 1
        else:
            base = {SMALL_WAW: 'و', SMALL_YA: 'ي', HIGH_YA: 'ي', HIGH_NUN: 'ن', 'ى': 'ي'}.get(c, c)
            if out and out[-1].base == '?':
                out[-1].base, out[-1].end = base, i + 1
            else:
                out.append(Letter('ء' if base in HAMZA else base, i, word))
                if c in (SMALL_WAW, SMALL_YA):
                    out[-1].marks = 'small'
                elif c == 'ى':
                    out[-1].marks = 'dotless'
        i += 1
    return out, sakt_after


def rules_of(text):
    """The marks of one verse: (rule, start, end)."""
    found = []
    every, sakt = letters_of(text)
    n_words = every[-1].word

    # The letters that open a sura are read by their names.
    plain = {}
    for l in every:
        plain.setdefault(l.word, []).append(l)
    openers = set()
    for w, ls in plain.items():
        if w <= 0 and ''.join(l.base for l in ls).replace('ي', 'ي') in OPENERS and not any(
                l.vowel or l.tanwin for l in ls):
            openers.add(w)
            found += [('madd-lazim', l.start, l.end) for l in ls if l.has(MADDAH)]

    # Letters that are written but not said when reading on.
    said = []
    for l in every:
        if l.word in openers or l.has(SILENT):
            continue
        if l.has(SILENT_JOINED) and not (l.word == n_words and l is every[-1]):
            continue
        said.append(l)
    if not said:
        return found

    # The unwritten half of a tanwin on a: the alif after it is silent when reading on.
    keep = []
    for i, l in enumerate(said):
        prev = keep[-1] if keep else None
        if prev is not None and prev.word == l.word and prev.has('\u064b') and l.base in 'اي' and l.still:
            if l.word == n_words:
                l.long = FATHA  # said as a long a when stopping
                keep.append(l)
            continue
        keep.append(l)
    said = keep

    # Which letters lengthen the vowel before them.
    for i, l in enumerate(said):
        prev = said[i - 1] if i else None
        if prev is None or l.long:
            continue
        if l.vowel or l.tanwin or l.has(SHADDA) or l.has(SUKUN) or l.has(EASED):
            continue
        same = prev.word == l.word
        if same and prev.vowel == FATHA and (l.base == 'ا' or l.has('dotless')):
            l.long = FATHA
        elif same and l.base == 'ا' and prev.has(IMALA):
            l.long = KASRA
        elif same and l.base == 'و' and prev.vowel == DAMMA:
            l.long = DAMMA
        elif same and l.base == 'ي' and prev.vowel == KASRA:
            l.long = KASRA

    final = said[-1]
    last = len(said) - 1
    while said[last].has('small'):  # the lengthened pronoun -hu, -hi: dropped when stopping
        last -= 1
    final = said[last]

    def mark(rule, a, b=None):
        found.append((rule, a.start, (b or a).end))

    for i, l in enumerate(said[:last + 1]):
        nxt = said[i + 1] if i < last else None
        prev = said[i - 1] if i else None
        stop = l is final
        joined = nxt is not None and nxt.word != l.word
        rest = joined and l.word in sakt  # a short silence: the letters do not touch

        # n without a vowel, and tanwin
        if not stop and ((l.base == 'ن' and l.still) or l.tanwin) and nxt.base != WASLA and not rest \
                and not (nxt.long and not joined):
            t = nxt.base
            if t in THROAT:
                rule = 'izhar'
            elif t == 'ب':
                rule = 'iqlab'
            elif t in 'نمويلر':
                rule = 'izhar' if not joined else 'idgham' if t in 'لر' else 'idgham-ghunna'
            elif t in IKHFA:
                rule = 'ikhfa'
            else:
                raise ValueError(f'n before {t!r} in {text}')
            mark(rule, l)

        # m without a vowel
        elif not stop and l.base == 'م' and l.still and nxt.base != WASLA:
            mark({'ب': 'mim-ikhfa', 'م': 'mim-idgham'}.get(nxt.base, 'mim-izhar'), l)

        # doubled n and m
        if l.base in 'نم' and l.has(SHADDA):
            before = said[i - 1] if i else None
            from_join = before is not None and before.word != l.word and (
                before.tanwin or (before.base in 'نم' and before.still))
            if not from_join and not (i == 0):
                mark('ghunna', l)

        # letters that run into the next one
        elif not stop and l.still and l.base not in 'نم' and not l.has(SUKUN) and l.base not in ('ا', WASLA) \
                and nxt.has(SHADDA) and joined and not rest:
            mark('idgham-letters', l)
        elif not stop and l.still and not l.has(SUKUN) and not joined and nxt.has(SHADDA) and l.base == nxt.base \
                and l.base not in ('ا', WASLA, 'ل', 'ي'):
            mark('idgham-letters', l)  # yudrikkum, yuwajjihhu
        elif not stop and l.still and not l.has(SUKUN) and not joined and l.base in 'طدتذثق' and l.base != nxt.base:
            mark('idgham-letters', l)

        # the bounce of q, t, b, j, d
        if l.base in QALQALA:
            if stop and not (nxt and nxt.long):
                mark('qalqala', l)
            elif not stop and l.has(SUKUN):
                mark('qalqala', l)

        # long vowels
        if l.long and l.word not in openers:
            longer = None
            if nxt is not None:
                if nxt.base == 'ء' and not joined and not attached(plain[l.word], l):
                    longer = 'madd-muttasil'
                elif nxt.base == 'ء':
                    longer = 'madd-munfasil'
                elif not joined and (nxt.has(SHADDA) or (nxt.still and not nxt.long and nxt.base != WASLA)):
                    longer = 'madd-lazim'
            # At the end of a verse the sign is for those who read on without stopping.
            reading_on = i >= last and not longer
            if bool(longer) != l.has(MADDAH) and not reading_on:
                raise ValueError(f'long vowel at {l.start} ({longer}) disagrees with the sign: {text}')
            if longer:
                mark(longer, l)
        elif l.has(MADDAH) and l.word not in openers:
            raise ValueError(f'long-vowel sign at {l.start} not explained: {text}')
        if stop and prev is not None and prev.word == l.word and not l.long and not l.has('\u064b'):
            if prev.long and not prev.has(MADDAH) and not l.has(SHADDA):
                mark('madd-arid', prev)
            elif prev.base in 'وي' and prev.has(SUKUN):
                mark('madd-lin', prev)

        # r: heavy or light
        if l.base == 'ر':
            weight = weigh_r(said, i, stop)
            if weight:
                mark(f'ra-{weight}', l)

    # the l of the name Allah
    for w, ls in plain.items():
        bases = ''.join(l.base for l in ls)
        core = next((c for c in ('للهم', 'لله') if bases.endswith(c)), None)
        if not core or w in openers:
            continue
        at = len(ls) - len(core)
        second = ls[at + 1]
        before = ls[at - 1] if at else None
        if not second.has(SHADDA) or (core == 'للهم' and not ls[-1].has(SHADDA)):
            continue
        if before is not None and before.base not in (WASLA, 'ا') and not (
                before.base in 'وف' and ls[at].vowel == KASRA):  # wa-lillah, fa-lillah
            continue
        if ls[at].vowel == KASRA:
            weight = 'light'
        else:
            k = at - 1  # the vowel that is heard just before the name
            heard = None
            while k >= 0 and heard is None:
                heard = ls[k].vowel
                k -= 1
            if heard is None:
                earlier = [l for l in said if l.word < w]
                if not earlier:
                    heard = FATHA  # one starts with "a"
                elif earlier[-1].tanwin:
                    heard = KASRA
                else:
                    heard = earlier[-1].long or earlier[-1].vowel
            if heard is None:
                raise ValueError(f'the name after a silent letter: {text}')
            weight = 'light' if heard == KASRA else 'heavy'
        found.append((f'lam-{weight}', ls[at + 1].start, ls[at + 1].end))

    # The small mim of printed copies must stand exactly where n turns into m.
    # (At the end of a verse the sign is for those who read on into the next one.)
    end = next((l.start for l in said[-2:] if l.word == n_words and l.tanwin), len(text))
    signs = {i for i, c in enumerate(text) if c in MIM_SIGNS and i < end}
    ours = {i for r, a, b in found if r == 'iqlab' for i in range(a, b) if i in signs}
    if signs != ours or len(signs) != sum(r == 'iqlab' for r, _, _ in found):
        raise ValueError(f'the small mim disagrees: {text}')

    # The copy writes the sign for "no vowel" on an n or m only where it is said clearly.
    # (75:27 has a short silence there instead of a rule.)
    clear = {l.start for l in every if l.base in 'نم' and l.has(SUKUN) and l is not final
             and l.word not in sakt}
    ours = {a for r, a, b in found if r in ('izhar', 'mim-izhar') and SUKUN in text[a:b]}
    plainly = sum(r in ('izhar', 'mim-izhar') and not set(text[a:b]) & set(TANWIN) for r, a, b in found)
    if clear != ours or len(clear) != plainly:
        raise ValueError(f'the sign for a clear n or m disagrees: {text}')
    return sorted(found, key=lambda m: (m[1], m[0]))


def attached(word, l):
    """True for the "ya" of calling and the "ha" of pointing, written onto the next word."""
    at = word.index(l)
    head = ''.join(x.base for x in word[:at + 1])
    rest = ''.join(x.base for x in word[at + 1:])
    if head in ('يا', 'ويا', 'فيا') and rest and word[at + 1].vowel:
        return True
    # ha-antum, ha-ula'i. Al-Dani lists the second among the hamzas of a new word (al-Taysir p. 30).
    return head in ('ها', 'فها', 'وها', 'ءها', 'لها', 'بها') and rest.startswith(('ءنت', 'ءلاء'))


def weigh_r(said, i, stop):
    l = said[i]
    if l.has(IMALA):
        return 'light'
    own = l.vowel or l.tanwin
    if own and not (stop and not l.has('\u064b')):
        return 'light' if own == KASRA else 'heavy'
    if i == 0:
        return None
    word = ''.join(x.base for x in said if x.word == l.word)
    prev = said[i - 1]
    if not stop:
        if prev.base == WASLA:
            return 'heavy'
        nxt = said[i + 1]
        if prev.vowel == KASRA:
            if nxt.word == l.word and nxt.base in HIGH:
                return None if nxt.vowel == KASRA or nxt.tanwin == KASRA else 'heavy'
            return 'light'
        return 'heavy'
    # Stopping on it: its own vowel is dropped.
    if word.endswith(('مصر', 'القطر')) or word in ('يسر', 'ونذر') and own == KASRA:
        return None  # the books allow both
    if prev.base == 'ي' and (prev.long == KASRA or prev.has(SUKUN)):
        return 'light'
    if prev.vowel == KASRA:
        return 'light'
    if prev.has(SUKUN) and prev.base not in 'وي' and i > 1 and said[i - 2].vowel == KASRA:
        return None if prev.base in HIGH else 'light'
    return 'heavy'


def build():
    lines = []
    for row in open(TEXT, encoding='utf-8'):
        if not row[0].isdigit():
            continue
        s, a, text = row.rstrip('\n').split('|')
        marks = ''.join(
            f'{RULES[r]}{start}' + ('' if end - start == 2 else f'.{end - start}')
            for r, start, end in rules_of(text))
        lines.append(f'{s}|{a}|{marks}\n')
    return ''.join(lines)


if __name__ == '__main__':
    made = build()
    if '--check' in sys.argv:
        if open(OUT, encoding='utf-8').read() != made:
            sys.exit('assets/quran/tajweed.txt is out of date: run python3 tool/build_tajweed.py')
        print('tajweed: 6,236 verses agree with the text')
    else:
        open(OUT, 'w', encoding='utf-8').write(made)
        print(f'wrote {OUT}: {len(made):,} bytes')
