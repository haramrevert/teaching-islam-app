#!/usr/bin/env python3
"""Check the Quran text that memorizing mode shows (assets/quran/mushaf/).

    python3 tool/check_quran.py                  # what the build check runs
    python3 tool/check_quran.py --write          # write transliteration.txt again
    python3 tool/check_quran.py --medina hafs.json   # compare with the Medina printing again

1. The Arabic and the English are byte for byte the files that were compared with their sources.
2. Every sura has its full number of verses, in order.
3. The Arabic says the same, letter by letter and vowel by vowel, as the text the King Fahd
   Complex publishes for its Medina printing. That text is not bundled (its own font is needed to
   draw it); tool/medina_fingerprints.json holds one fingerprint per sura made from it.
4. The transliteration is what tool/quran_translit.py makes of the Arabic, word for word.
5. The verses on the word pages (assets/quran/verses.tsv, built from MASAQ by
   tool/build_quran.py) have the same letters as Tanzil, so no word is lost on the way.
"""
import argparse
import hashlib
import json
import os
import re
import sys
import unicodedata

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from quran_translit import SIGNS, translit  # noqa: E402

DIR = os.path.join(HERE, '..', 'assets', 'quran', 'mushaf')
PRINTS = os.path.join(HERE, 'medina_fingerprints.json')
SHA256 = {
    'tanzil-uthmani.txt': '77804389b640df947b84baef699f7d58325b3d2d68d4d067953ca7015e0be946',
    'pickthall.txt': '9774d038a43247d10acaeafffdd4e0ccf321b374dada9763e86a7a5dd7e23325',
}
VERSES = [7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99, 128, 111, 110, 98, 135, 112, 78,
          118, 64, 77, 227, 93, 88, 69, 60, 34, 30, 73, 54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35, 38, 29,
          18, 45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18, 12, 12, 30, 52, 52, 44, 28, 28, 20, 56, 40,
          31, 50, 40, 46, 42, 29, 19, 36, 25, 22, 17, 19, 26, 30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8, 11, 11, 8, 3, 9,
          5, 4, 7, 3, 6, 3, 5, 4, 5, 6]

# Tanzil and the Complex write the same marks with different characters. Both sides are turned
# into one form before they are compared.
SAME = {
    '\u06e1': '\u0652', '\u06df': '\u0652',  # two shapes of the sukun and the "not heard" ring
    '\u0657': '\u064b', '\u065e': '\u064c', '\u0656': '\u064d',  # spread-out tanwin
    '\u08f0': '\u064b', '\u08f1': '\u064c', '\u08f2': '\u064d',
    '\u0640': '', '\u06e4': '', '\u0653': '',  # the joining line; the lengthening sign (see README)
    '\u0655': '\u0654',  # a hamza below its seat or above it
    '\u0649': '\u064a', '\u06cc': '\u064a', '\u06ea': '\u065c', '\u06eb': '\u06ec',
}
# Words the two write in ways no rule above covers. Each was compared by eye: same letters heard,
# same vowels. (sura, verse, number of the word): it is left out of the fingerprint.
BY_EYE = {
    (2, 72, 4),  # faddāraʾtum: the hamza has a place of its own in one text, none in the other
    (17, 7, 12),  # liyasūʾū: one text adds the small waw for the long u, the other leaves it out
}


def read(name):
    out = {}
    with open(os.path.join(DIR, name), encoding='utf-8') as f:
        for line in f:
            if line.startswith('#') or not line.strip():
                continue
            s, a, text = line.rstrip('\n').split('|')
            out[int(s), int(a)] = text
    return out


# The two texts spell some words differently: only the consonants are compared, without
# vowels, long-vowel letters, hamza seats or doubled letters (al-layl is written with one lam).
WEAK = set('اٱأإآءؤئىيوۥۦیـ')
# Spellings the rule above can't join. Each was compared by eye: same word, other spelling.
SPELLED_APART = {
    (2, 245): 'yabsuṭu: Tanzil writes the ṣād with a small sīn above it, MASAQ writes sīn',
    (7, 69): 'basṭatan: the same ṣād with a small sīn',
    (72, 16): "wa-allawi: MASAQ keeps the nūn of an-law, Tanzil writes it as assimilated",
}


def consonants(text):
    text = unicodedata.normalize('NFD', text)
    text = ''.join(c for c in text if unicodedata.category(c) not in ('Mn', 'Zs', 'Lm')
                   and c not in WEAK and not '\u06d6' <= c <= '\u06ed')
    return re.sub(r'(.)\1+', r'\1', text.replace('ة', 'ت'))


def check_word_pages(arabic):
    """Every verse on the word pages against Tanzil."""
    errors = []
    path = os.path.join(DIR, '..', 'verses.tsv')
    with open(path, encoding='utf-8') as f:
        rows = [line.rstrip('\n').split('\t') for line in f if line.strip()]
    if [(int(s), int(a)) for s, a, _ in rows] != list(arabic):
        errors.append('verses.tsv: verses are missing, repeated or out of order')
    for s, a, text in rows:
        k = (int(s), int(a))
        if k in arabic and k not in SPELLED_APART and consonants(text) != consonants(arabic[k]):
            errors.append(f'{s}:{a}: the word pages show {text}, Tanzil has {arabic[k]}')
    return errors


def plain(word):
    """One form for a word, whoever wrote it."""
    # The sound "ʾā": a hamza on the joining line and an alif, or an alif with both signs.
    word = re.sub('\u0640\u064e?\u0654\u064e?\u0627', '\u0623', word)
    word = ''.join(SAME.get(c, c) for c in word)
    # A hamza above a carrier is one letter in one text and two characters in the other.
    word = unicodedata.normalize('NFD', word)
    out, marks = '', ''
    for c in word:
        if unicodedata.category(c) == 'Mn':
            marks += c
        else:
            out += ''.join(sorted(marks)) + c
            marks = ''
    word = out + ''.join(sorted(marks))
    # Before a b, the n of a tanwin turns to m: written as tanwin + m or as one vowel + m.
    for two, one in (('\u064b', '\u064e'), ('\u064c', '\u064f'), ('\u064d', '\u0650')):
        word = re.sub(two + '(?=[\u0651\u0654\u0655]*[\u06e2\u06ed])', one, word)
    return word


def joined(sura, verse, words):
    """A verse in the form that is compared. Spaces are left out: "law mā" (15:7) is one word in
    one text and two in the other."""
    return ''.join('?' if (sura, verse, i) in BY_EYE else plain(w) for i, w in enumerate(words, 1))


def fingerprint(sura, verses):
    """[verses]: the words of each verse of one sura, in order."""
    text = '\n'.join(joined(sura, a, words) for a, words in enumerate(verses, 1))
    return hashlib.sha256(text.encode()).hexdigest()[:16]


def words_of(text):
    return SIGNS.sub('', text).split()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--write', action='store_true')
    ap.add_argument('--medina', metavar='FILE')
    args = ap.parse_args()
    errors = []

    for name, want in SHA256.items():
        with open(os.path.join(DIR, name), 'rb') as f:
            got = hashlib.sha256(f.read()).hexdigest()
        if got != want:
            errors.append(f'{name} was changed (sha256 {got}). The Quran text must stay exactly as published.')

    arabic, english = read('tanzil-uthmani.txt'), read('pickthall.txt')
    keys = [(s, a) for s, n in enumerate(VERSES, 1) for a in range(1, n + 1)]
    for name, text in (('tanzil-uthmani.txt', arabic), ('pickthall.txt', english)):
        if list(text) != keys:
            errors.append(f'{name}: verses are missing, repeated or out of order')
    if errors:
        report(errors)

    if args.medina:
        with open(args.medina, encoding='utf-8') as f:
            medina = json.load(f)
        starts = medina['ayah_starts'] + [len(medina['words'])]
        theirs = {k: medina['words'][starts[i]:starts[i + 1]] for i, k in enumerate(keys)}
        for k in keys:
            ours, medinan = joined(*k, words_of(arabic[k])), joined(*k, theirs[k])
            if ours != medinan:
                errors.append(f'{k[0]}:{k[1]}: ours {arabic[k]}, Medina {" ".join(theirs[k])}')
        if errors:
            report(errors)
        prints = [fingerprint(s, [theirs[s, a] for a in range(1, n + 1)]) for s, n in enumerate(VERSES, 1)]
        with open(PRINTS, 'w', encoding='utf-8') as f:
            json.dump({'source': medina['provenance']['text']['package'] + ', King Fahd Glorious Quran Printing '
                                 'Complex, as published in the npm package @quran.ws/text 0.1.0 (CC BY 4.0)',
                       'sha256_of_source': medina['provenance']['text']['sha256'],
                       'suras': prints}, f, indent=1)
            f.write('\n')

    with open(PRINTS, encoding='utf-8') as f:
        prints = json.load(f)['suras']
    for s, n in enumerate(VERSES, 1):
        if fingerprint(s, [words_of(arabic[s, a]) for a in range(1, n + 1)]) != prints[s - 1]:
            errors.append(f'sura {s} differs from the Medina printing')

    errors += check_word_pages(arabic)

    lines = ['# Made by tool/quran_translit.py from tanzil-uthmani.txt. Do not edit by hand.']
    for (s, a), text in arabic.items():
        t = translit(text)
        if len(t.split(' ')) != len(words_of(text)):
            errors.append(f'{s}:{a}: the transliteration has a different number of words')
        lines.append(f'{s}|{a}|{t}')
    made = '\n'.join(lines) + '\n'
    path = os.path.join(DIR, 'transliteration.txt')
    if args.write:
        with open(path, 'w', encoding='utf-8') as f:
            f.write(made)
    with open(path, encoding='utf-8') as f:
        if f.read() != made:
            errors.append('transliteration.txt is out of date: run python3 tool/check_quran.py --write')
    if errors:
        report(errors)
    print(f'Quran text: {len(arabic)} verses in {len(VERSES)} suras match their sources.')


def report(errors):
    for e in errors[:40]:
        print('ERROR', e)
    print(f'{len(errors)} problem(s)')
    sys.exit(1)


if __name__ == '__main__':
    main()
