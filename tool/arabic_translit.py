"""Transliterate fully vowelled Arabic the way the Arabic lessons read it aloud.

Unlike translit.py (dictionary forms for root cards), this keeps the case endings, joins the
article ("al-" at the start, "l-" after a vowel) and drops a joining hamza after a vowel:
    الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ  ->  al-ḥamdu li-llāhi rabbi l-ʿālamīna

The article is always written with l (al-shams), as in the rest of the app; the lesson on sun
letters explains how it is said. tool/check_content.py uses `plain` to compare a lesson's
transliteration of a Quran word with the vowels in the app's own Quran text.
"""
import re

FATHA, DAMMA, KASRA, SUKUN, SHADDA, DAGGER = '\u064e', '\u064f', '\u0650', '\u0652', '\u0651', '\u0670'
TANWIN = {'\u064b': 'an', '\u064c': 'un', '\u064d': 'in'}
VOWEL = {FATHA: 'a', DAMMA: 'u', KASRA: 'i'}
MARKS = set(TANWIN) | set(VOWEL) | {SUKUN, SHADDA, DAGGER}
CONS = {
    'ب': 'b', 'ت': 't', 'ث': 'th', 'ج': 'j', 'ح': 'ḥ', 'خ': 'kh', 'د': 'd', 'ذ': 'dh', 'ر': 'r',
    'ز': 'z', 'س': 's', 'ش': 'sh', 'ص': 'ṣ', 'ض': 'ḍ', 'ط': 'ṭ', 'ظ': 'ẓ', 'ع': 'ʿ', 'غ': 'gh',
    'ف': 'f', 'ق': 'q', 'ك': 'k', 'ل': 'l', 'م': 'm', 'ن': 'n', 'ه': 'h', 'و': 'w', 'ي': 'y',
    'ء': 'ʾ', 'أ': 'ʾ', 'إ': 'ʾ', 'ؤ': 'ʾ', 'ئ': 'ʾ', 'ة': 't',
}
# Words whose long ā is said but not written in ordinary spelling (after stripping marks).
HIDDEN_A = [
    (re.compile('هَ(?=ذ[َِ])'), 'هَا'),
    (re.compile('ذَلِك'), 'ذَالِك'),
    (re.compile('هَؤُلَاء'), 'هَاؤُلَاء'),
    (re.compile('أُولَئِك'), 'أُلَائِك'),
    (re.compile('أُو(?=ل(?:ُو|ِي|َاء|َات))'), 'أُ'),
    (re.compile('لَكِن'), 'لَاكِن'),
    (re.compile('(رّ?َ?ّ?)حْمَن'), r'\1حْمَان'),
    (re.compile('إِلَ(?=ه)'), 'إِلَا'),
]


def _letters(word):
    """[(letter, marks)]"""
    out = []
    for ch in word:
        if ch in MARKS and out:
            out[-1][1] += ch
        elif ch not in 'ـ':
            out.append([ch, ''])
    return out


def _sounds(ls):
    """Transliterate a list of letters that starts with a pronounced letter."""
    s = ''
    i = 0
    while i < len(ls):
        ch, m = ls[i]
        nxt = ls[i + 1] if i + 1 < len(ls) else ('', '')
        last = i == len(ls) - 1
        if ch == 'آ':
            s += ('' if not s else 'ʾ') + 'ā'
        elif ch in 'اى' and not m:
            if s.endswith('a'):
                s = s[:-1] + 'ā'
            elif not s:
                s += 'i'
            # else: silent (after a plural ū, or a seat for the tanwin before it)
        elif ch in 'اى' and set(m) & set(TANWIN):
            if s.endswith('a'):
                s = s[:-1]
            s += TANWIN[[c for c in m if c in TANWIN][0]]
        elif ch == 'ا':
            s += ''.join(VOWEL.get(c, '') for c in m)
        elif ch == 'و' and not m and s.endswith('u'):
            s = s[:-1] + 'ū'
        elif ch == 'ي' and not m and s.endswith('i'):
            s = s[:-1] + 'ī'
        else:
            c = CONS.get(ch)
            if c is None:
                raise ValueError(f'no letter for {ch!r}')
            if ch in 'أإء' and not s:
                c = ''
            if SHADDA in m:
                c += c
            s += c
            for x in m:
                s += VOWEL.get(x, '') or TANWIN.get(x, '')
            if DAGGER in m:
                s = s.removesuffix('a') + 'ā'
            # tanwin -an is followed by a silent alif
            if '\u064b' in m and nxt[0] in ('ا', 'ى') and not nxt[1]:
                i += 1
        i += 1
    return s


ARTICLE = re.compile('^((?:[وف]َ)?(?:[بك][ِ َ]|تَ)?)ال(?=ْ|.[\u064e-\u0650]?ّ|ا|ِا)')
LI_ARTICLE = re.compile('^((?:[وف]َ)?)(ل[َِ])ل(?=ْ|.[\u064e-\u0650]?ّ)')


def word(w, lead=0, after_vowel=False):
    """One word. `lead` is how many letters at the front are attached particles (wa-, bi-, fa-)."""
    w = w.replace('ٱ', 'ا').replace('ۡ', SUKUN)
    # one order for the marks: shadda, then the vowel
    w = re.sub('([\u064b-\u0650\u0652\u0670]+)\u0651', '\u0651\\1', w)
    for rx, to in HIDDEN_A:
        w = rx.sub(to, w)
    plain_w = re.sub('[\u064b-\u0652\u0670]', '', w)
    front = {'': '', 'وَ': 'wa-', 'فَ': 'fa-', 'بِ': 'bi-', 'كَ': 'ka-', 'لِ': 'li-', 'لَ': 'la-',
             'تَ': 'ta-', 'أَ': 'a-', 'سَ': 'sa-', 'يَ': 'ya-'}

    def lead_text(s):
        return ''.join(front[p] for p in re.findall('.[\u064b-\u0652]?', s))

    m = re.match('^((?:.[\u064e-\u0650])*?)(ا?)لل?ّ?َ?ه([\u064e-\u0650]?)(مّ?َ?)?$', w)
    if m and plain_w.endswith(('الله', 'لله', 'اللهم')) and 'ّ' in w:
        lead_s = m.group(1)
        end = VOWEL.get(m.group(3), '') + ('mma' if m.group(4) else '')
        if lead_s:
            if plain_w.endswith('لله') and not m.group(2) and not lead_s.endswith(('لِ', 'لَ')):
                lead_s += 'لِ'
            return lead_text(lead_s) + 'llāh' + end
        return ('llāh' if after_vowel else 'Allāh') + end
    m = ARTICLE.match(w)
    if m and not plain_w.lstrip('وف').startswith('التق'):  # iltaqā, "met", has no article
        rest = w[m.end():].removeprefix(SUKUN)
        ls = _letters(rest)
        ls[0][1] = ls[0][1].replace(SHADDA, '')
        pre = lead_text(m.group(1))
        art = 'l-' if pre or after_vowel else 'al-'
        if ls[0][0] == 'ا' and not ls[0][1]:
            return pre + art + _wasl(ls)
        return pre + art + _sounds(ls)
    m = LI_ARTICLE.match(w)
    if m:
        rest = w[m.end():].removeprefix(SUKUN)
        ls = _letters(rest)
        if plain_w.lstrip('وف').startswith(('للذي', 'للتي')):
            return lead_text(m.group(1) + m.group(2)) + 'll' + _sounds(ls)
        ls[0][1] = ls[0][1].replace(SHADDA, '')
        return lead_text(m.group(1) + m.group(2)) + 'l-' + _sounds(ls)
    ls = _letters(w)
    pre = ''
    for ch, mk in ls[:lead]:
        pre += 'l-' if ch + mk == 'لْ' else front[ch + mk]  # fal-yaktub, "let him write"
    ls = ls[lead:]
    if ls[0][0] == 'ا' and not set(ls[0][1]) & set(VOWEL):
        body = _wasl(ls)
        if pre or after_vowel:
            body = body[1:]
        return pre + body
    return pre + _sounds(ls)


def _wasl(ls):
    """A joining hamza at the start: u before a verb whose third letter has u, else i."""
    if ls[1][0] == 'ل' and SHADDA in ls[1][1]:  # alladhī, allatī
        return 'a' + _sounds(ls[1:])
    third = ls[2][1] if len(ls) > 2 else ''
    first = ls[1]
    if SHADDA in first[1]:  # ittakhadha, ittaqū
        third = ''
    return ('u' if DAMMA in third and ls[1][0] + ls[2][0] not in ('مر', 'بن', 'سم') else 'i') \
        + _sounds(ls[1:])


def sentence(words, leads=None):
    """Several words read on without a pause. `leads` gives `lead` for each word."""
    out = []
    after = False
    for i, w in enumerate(words):
        t = word(w, (leads or [0] * len(words))[i], after)
        if out and not after and t.startswith(('l-', 'll')) and not t.startswith('al'):
            t = 'a' + t
        # a long vowel or a vowel at the end lets the next joining hamza drop
        after = t[-1] in 'aiuāīū'
        out.append(t)
    return ' '.join(out)


def plain(t):
    """A transliteration without hyphens, capitals and spaces, for comparing two of them."""
    return re.sub(r"[-\s.,;:!?“”\"'«»()]", '', t).lower()
