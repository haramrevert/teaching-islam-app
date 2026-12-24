"""Transliterate Tanzil's Uthmani Quran text, verse by verse, into the app's system.

It follows how a verse is recited when it is read in one breath and stopped at its end: the
connecting alif is silent after a vowel ("bismi llāhi r-raḥmāni"), and at the end of the verse the
last short vowel is dropped ("r-raḥīm"). It writes words, not the finer rules of recitation (tajwid):
"min rabbihim", not "mir rabbihim".
"""
import re

C = {'ب': 'b', 'ت': 't', 'ث': 'th', 'ج': 'j', 'ح': 'ḥ', 'خ': 'kh', 'د': 'd', 'ذ': 'dh', 'ر': 'r', 'ز': 'z',
     'س': 's', 'ش': 'sh', 'ص': 'ṣ', 'ض': 'ḍ', 'ط': 'ṭ', 'ظ': 'ẓ', 'ع': 'ʿ', 'غ': 'gh', 'ف': 'f', 'ق': 'q',
     'ك': 'k', 'ل': 'l', 'م': 'm', 'ن': 'n', 'ه': 'h', 'و': 'w', 'ي': 'y', 'ى': 'y', 'ة': 't',
     'ء': 'ʾ', 'أ': 'ʾ', 'إ': 'ʾ', 'ؤ': 'ʾ', 'ئ': 'ʾ', 'ا': '', 'ٱ': ''}
HAMZA = set('ءأإؤئ')
FATHA, DAMMA, KASRA, SUKUN, SHADDA = '\u064e', '\u064f', '\u0650', '\u0652', '\u0651'
SHORT = {FATHA: 'a', DAMMA: 'u', KASRA: 'i'}
TANWIN = {'\u064b': 'an', '\u064c': 'un', '\u064d': 'in'}
DAGGER, MADDA, HAMZA_ABOVE = '\u0670', '\u0653', '\u0654'
SMALL_WAW, SMALL_YA, SILENT, SILENT_JOINED = '\u06e5', '\u06e6', '\u06df', '\u06e0'
HIGH_YA, HIGH_NUN = '\u06e7', '\u06e8'
SIGNS = re.compile('[\u06d6-\u06db\u06de\u06e9]| \u06dc')  # pause signs, quarter marks, prostration marks
MARKS = re.compile('[\u064b-\u0655\u0670\u06dc\u06df-\u06e8\u06ea-\u06ed]')
LETTERS = {'ا': 'alif', 'ل': 'lām', 'م': 'mīm', 'ص': 'ṣād', 'ر': 'rā', 'ك': 'kāf', 'ه': 'hā', 'ي': 'yā',
           'ع': 'ʿayn', 'ط': 'ṭā', 'س': 'sīn', 'ح': 'ḥā', 'ق': 'qāf', 'ن': 'nūn'}
# The letters that open some suras, read by their names.
OPENINGS = {'الم', 'المص', 'الر', 'المر', 'كهيعص', 'طه', 'طسم', 'طس', 'يس', 'ص', 'حم', 'عسق', 'ق', 'ن'}
NBSP = '\u00a0'
# Spellings that no rule covers, with the reading written out by hand.
SPECIAL = {
    'فَٱدَّٰرَْٰٔتُمْ': 'faddāraʾtum',  # 2:72, a hamza without a seat
    'لْـَٔيْكَةِ': 'l-aykati',  # 26:176 and 38:13, the article written without its alif
    'ءَا۬عْجَمِىٌّ': 'aʾaʿjamiyyun',  # 41:44, the second hamza is softened
    'بِأَييِّكُمُ': 'biʾayyikumu',  # 68:6, one of the two ya's is only written
}


def parse(word):
    """The letters of a word, each with the set of marks on it."""
    out = []
    i = 0
    while i < len(word):
        ch = word[i]
        i += 1
        marks = ''
        while i < len(word) and MARKS.match(word[i]):
            marks += word[i]
            i += 1
        if ch == '\u0640':  # the line that carries a small letter or a hamza
            if HAMZA_ABOVE in marks:
                before, _, after = marks.partition(HAMZA_ABOVE)
                # A small long vowel before the hamza belongs to the letter before it.
                small = ''.join(m for m in before if m in SMALL_WAW + SMALL_YA + DAGGER + MADDA)
                if small and out:
                    out[-1][1] += small
                out.append(['ء', ''.join(m for m in before if m not in small) + after])
            elif HIGH_YA in marks:
                rest = marks.replace(HIGH_YA, '')
                out.append(['ي', rest])
            elif HIGH_NUN in marks:
                out.append(['ن', marks.replace(HIGH_NUN, '') or SUKUN])
            elif out:
                out[-1][1] += marks
            continue
        if HAMZA_ABOVE in marks and ch in 'اىيو':
            out.append(['ء', marks.replace(HAMZA_ABOVE, '')])
            continue
        if HIGH_YA in marks:  # a small ya after its letter
            out.append([ch, marks.replace(HIGH_YA, '')])
            out.append(['ي', ''])
            continue
        if ch == SMALL_WAW or ch == SMALL_YA:
            out[-1][1] += ch + marks
            continue
        if ch not in C:
            raise ValueError(f'unexpected {ch!r} (U+{ord(ch):04X}) in {word!r}')
        out.append([ch, marks])
    return out


def is_allah(ls, i):
    """The name of God starts at ls[i], its first (silent) lam."""
    return (i + 2 < len(ls) and ls[i][0] == 'ل' and ls[i + 1][0] == 'ل' and ls[i + 2][0] == 'ه'
            and SHADDA in ls[i + 1][1] and FATHA in ls[i + 1][1] and DAGGER not in ls[i + 1][1]
            and SUKUN not in ls[i + 2][1]
            and (i + 3 == len(ls) or (ls[i + 3][0] == 'م' and SHADDA in ls[i + 3][1])))


def article(ls, i):
    """How many letters after the lam at ls[i] the article joins to: '' if it isn't one,
    else the letter the lam is heard as."""
    if i + 1 >= len(ls) or ls[i][0] != 'ل':
        return ''
    nxt = ls[i + 1]
    if SUKUN in ls[i][1]:
        return '' if nxt[0] in 'تثدذرزسشصضطظن' else 'l'  # lam + sun letter is a verb: iltaqā
    if not ls[i][1] and SHADDA in nxt[1]:
        return C[nxt[0]]
    return ''


def spell(word, first, last, prev):
    ls = parse(word)
    plain = ''.join(c for c, _ in ls)
    vowels = any(m in marks for _, marks in ls for m in FATHA + DAMMA + KASRA + SUKUN)
    if not vowels and plain in OPENINGS:
        return NBSP.join(LETTERS[c] for c in plain)
    if word in SPECIAL:
        return SPECIAL[word]
    # The call "O ...!" is written as part of the next word.
    call = re.match('(وَ)?يَـٰٓ?(?!بِسَ)', word)
    if call:
        rest = word[call.end():]
        return ('wa' if call[1] else '') + 'yā' + NBSP + spell(rest, False, last, prev)
    out = ''
    i = 0
    n = len(ls)
    while i < n:
        c, m = ls[i]
        # --- the connecting alif, silent unless the verse begins with it
        if c == 'ٱ':
            lam = i + 1 < n and ls[i + 1][0] == 'ل'
            begin = first and not out
            if is_allah(ls, i + 1):
                out += ('a' if begin else '') + 'llāh'
                i += 3
                c, m = ls[i]
                out += vowel(m)
                i += 1
                continue
            if lam and SHADDA in ls[i + 1][1]:  # alladhī, allatī; al-layl
                night = i + 2 < n and ls[i + 2][0] in 'يى'
                out += ('a' if begin else '') + ('l-l' if night else 'll') + vowel(ls[i + 1][1])
                i += 2
                continue
            heard = article(ls, i + 1) if lam else ''
            if heard:
                out += ('a' if begin else '') + heard + '-'
                i += 2
                c, m = ls[i]
                if c == 'ٱ':  # al-ism, al-istighfār: the second alif is silent too
                    i += 1
                    continue
                if heard != 'l' or SHADDA in m:
                    m = m.replace(SHADDA, '')
                ls[i] = [c, m]
                if c == 'ا':
                    out += 'ā'
                    i += 1
                continue
            if begin:
                k = i + 2
                while k < n and not any(x in ls[k][1] for x in SHORT):
                    k += 1
                noun = re.match('ٱ(سم|بن|مر)', plain)
                out += 'u' if k < n and DAMMA in ls[k][1] and SHADDA not in ls[i + 1][1] and not noun else 'i'
            i += 1
            continue
        # --- "li" or "la" joined to the article: lil-muttaqīn, lin-nās, lillāhi, lilladhīna
        if c == 'ل' and (KASRA in m or FATHA in m) and out in ('', 'wa', 'fa', 'a', 'ʾa') and i + 1 < n and ls[i + 1][0] == 'ل':
            v = vowel(m)
            if i + 2 < n and is_allah([['ل', '']] + ls[i + 1:], 0) and not ls[i + 1][1].replace(SHADDA, '').replace(FATHA, ''):
                out += 'l' + v + 'llāh' + vowel(ls[i + 2][1])
                i += 3
                continue
            heard = article(ls, i + 1)
            if heard:
                out += 'l' + v + heard + '-'
                i += 2
                if i < n:
                    ls[i][1] = ls[i][1].replace(SHADDA, '')
                continue
        # --- the question "is it that the...?": āllāhu, ādh-dhakarayni, āl-āna
        if c == 'ا' and MADDA in m and out == 'a' and i + 1 < n and (is_allah(ls, i + 1) or article(ls, i + 1)):
            if is_allah(ls, i + 1):
                out = 'āllāh' + vowel(ls[i + 3][1])
                i += 4
            else:
                out = 'ā' + article(ls, i + 1) + '-'
                i += 2
                ls[i][1] = ls[i][1].replace(SHADDA, '')
            continue
        # --- letters that are written but not heard
        if SILENT in m:
            i += 1
            continue
        if SILENT_JOINED in m:  # anā: long only when one stops on it
            if last and i == n - 1:
                out = out[:-1] + 'ā'
            i += 1
            continue
        if c in 'اى' and out[-1:] == 'ē':
            i += 1
            continue
        if c == 'ا':
            if out[-1:] == 'a':
                out = out[:-1] + 'ā'
            elif re.search('[^aiuāīū]$', out) and not out.endswith(('an',)):
                out += 'ā'
            i += 1
            continue
        own = any(x in m for x in SHORT) or any(x in m for x in TANWIN) or SUKUN in m or SHADDA in m
        if c in 'ىوي' and not own:
            if DAGGER in m:
                out = (out[:-1] if out[-1:] == 'a' else out) + 'ā'
            elif c == 'ى' and out.endswith('an') and any(x in ls[i - 1][1] for x in TANWIN):
                pass
            elif c == 'و' and out[-1:] == 'u':
                out = out[:-1] + 'ū'
            elif c in 'ىي' and out[-1:] == 'i':
                out = out[:-1] + 'ī'
            elif c in 'ىي' and out[-1:] == 'a':
                out = out[:-1] + 'ā'
            elif out[-1:] in ('ī', 'ū', 'ā'):
                pass
            elif c in 'ىي' and i == n - 1 or c in 'ىي' and ls[i - 1][1] == SHADDA + KASRA:
                out += 'ī'
            else:
                out += C[c]
            if SMALL_YA in m and FATHA in m:
                out += 'ya'
            i += 1
            continue
        s = C[c]
        if c == 'ص' and '\u06dc' in m:
            s = 's'  # a small sin above: this reading says s (2:245, 7:69)
        if c in HAMZA and SUKUN not in m and (not out or out[-1] == '-'):
            s = ''
        if SHADDA in m and i > 0 and not (ls[i - 1][0] == c and not ls[i - 1][1]):
            s = s * 2  # yudrikkum: the first k is written as its own letter there
        out += s + vowel(m)
        i += 1
    return out


def vowel(m):
    v = ''
    for x, t in list(SHORT.items()) + list(TANWIN.items()):
        if x in m:
            v = t
            break
    if DAGGER in m:
        return 'ā'
    if SMALL_WAW in m:
        return 'ū'
    if SMALL_YA in m:
        # ātāniya: the small ya can carry a vowel of its own
        after = m[m.index(SMALL_YA) + 1:]
        return 'iya' if FATHA in after else 'ī'
    if '\u06ea' in m:
        return 'ē'  # majrēhā, the one leaning vowel in this reading
    return v


def pause(t, word):
    """The last word of a verse as it is heard when one stops there."""
    ls = parse(word)
    c, m = ls[-1]
    k = len(ls) - 1
    while k > 0 and (SILENT in ls[k][1] or (ls[k][0] in 'اى' and not ls[k][1] and any(x in ls[k - 1][1] for x in TANWIN))):
        k -= 1
    c, m = ls[k]
    if c == 'ة':
        return re.sub('t(a|i|u|an|in|un)$', 'h', t)
    if '\u064b' in m:
        return t[:-2] + 'ā'
    if '\u064c' in m or '\u064d' in m:
        t = t[:-2]
    elif c == 'ه' and (SMALL_WAW in m or SMALL_YA in m):
        t = t[:-1]
    elif t[-1:] in 'aiu' and k == len(ls) - 1:
        t = t[:-1]
    if t.endswith('iy') and not t.endswith('iyy'):
        t = t[:-2] + 'ī'
    if t.endswith('uw') and not t.endswith('uww'):
        t = t[:-2] + 'ū'
    return t


def translit(verse):
    words = SIGNS.sub('', verse).split()
    out = []
    for i, w in enumerate(words):
        t = spell(w, i == 0, i == len(words) - 1, out[-1] if out else '')
        if w[0] == 'ٱ' and out and any(x in words[i - 1][-3:] for x in TANWIN):
            out[-1] += 'i'  # khayrani l-waṣiyyatu
        out.append(t)
    if not (len(words) and all(c not in words[-1] for c in FATHA + DAMMA + KASRA + SUKUN) and MARKS.sub('', words[-1]) in OPENINGS):
        out[-1] = pause(out[-1], words[-1])
    return ' '.join(out)
