# Transliterate fully vowelled Arabic (as in the Quranic Arabic Corpus lemmas) into the
# app's system: ā ī ū, ʾ ʿ, ḥ ṣ ḍ ṭ ẓ, th dh kh gh sh.
C = {'ب':'b','ت':'t','ث':'th','ج':'j','ح':'ḥ','خ':'kh','د':'d','ذ':'dh','ر':'r','ز':'z','س':'s','ش':'sh',
     'ص':'ṣ','ض':'ḍ','ط':'ṭ','ظ':'ẓ','ع':'ʿ','غ':'gh','ف':'f','ق':'q','ك':'k','ل':'l','م':'m','ن':'n',
     'ه':'h','و':'w','ي':'y','ء':'ʾ','أ':'ʾ','إ':'ʾ','ؤ':'ʾ','ئ':'ʾ','ة':'t'}
FATHA,DAMMA,KASRA,SUKUN,SHADDA='َ','ُ','ِ','ْ','ّ'
TAN={'ً':'an','ٌ':'un','ٍ':'in'}
DAGGER='ٰ'
def translit(s):
    if s.replace('ّ','').replace('َ','') in ('الله','اللّه','اللَه'): return 'Allāh'
    base=''.join(ch for ch in s if ch not in '\u064b\u064c\u064d\u064e\u064f\u0650\u0651\u0652\u0670')
    if base=='اللهم': return 'Allāhumma'
    s=s.replace('آ','ءَا').replace('ٱ','ا').replace('ۡ',SUKUN)
    out=[]; i=0; n=len(s)
    def nxt(j):
        return s[j] if j<n else ''
    while i<n:
        ch=s[i]
        if ch==' ': out.append(' '); i+=1; continue
        if ch=='ا':
            # long ā after fatha, else word-initial carrier (vowel follows) or silent
            if i+1<n and nxt(i+1) in (FATHA,DAMMA,KASRA):
                i+=1; continue  # carrier of a vowel
            if not out:
                out.append('i'); i+=1; continue  # hamzat al-wasl at the start: ikhtalafa
            if out and out[-1].endswith('a'):
                out[-1]=out[-1][:-1]+'ā'
            elif out and out[-1] and out[-1][-1] not in 'aiuāīū':
                out[-1]=out[-1]+'ā'
            i+=1; continue
        if ch=='ى':
            if out and out[-1].endswith('an'): pass
            elif out and out[-1].endswith('a'): out[-1]=out[-1][:-1]+'ā'
            else: out.append('ā')
            i+=1; continue
        if ch==DAGGER:
            if out and out[-1].endswith('a'): out[-1]=out[-1][:-1]+'ā'
            else: out.append('ā')
            i+=1; continue
        if ch in C:
            cons=C[ch]
            if ch in 'أإؤئء' and not out: cons=''   # initial hamza is not written
            j=i+1; shadda=False; vowel=''
            while j<n and s[j] in (FATHA,DAMMA,KASRA,SUKUN,SHADDA) or (j<n and s[j] in TAN):
                if s[j]==SHADDA: shadda=True
                elif s[j]==FATHA: vowel='a'
                elif s[j]==DAMMA: vowel='u'
                elif s[j]==KASRA: vowel='i'
                elif s[j] in TAN: vowel=TAN[s[j]]
                j+=1
            if ch=='ة':
                if out and out[-1][-1:]=='ā':
                    out.append('t')
                elif out and out[-1][-1:]=='a':
                    pass
                else:
                    out.append('a')
                i=j; continue
            # long vowels: waw after u, ya after i, with no vowel of their own
            before_alif = nxt(j)=='ا'
            if ch=='ي' and not vowel and not shadda and j>=n and out and out[-1][-1] not in 'aiuāīū':
                out.append('ī'); i=j; continue
            if ch=='و' and not vowel and not shadda and not before_alif and out and out[-1].endswith('u'):
                out[-1]=out[-1][:-1]+'ū'; i=j; continue
            if ch=='ي' and not vowel and not shadda and not before_alif and out and out[-1].endswith('i'):
                out[-1]=out[-1][:-1]+'ī'; i=j; continue
            out.append((cons*2 if shadda else cons)+vowel)
            i=j; continue
        i+=1
    t=''.join(out)
    return t
if __name__=='__main__':
    for w in ['طَهَّرَ','مُطَهَّرَة','تَطَهَّرْ','أَطْهَر','طَهُور','صَلاة','كِتاب','اللَّه','إِلَٰه','رَسُول','مُتَطَهِّر','قُرْءَان','ءَامَنَ','شَهِيد','تَطْهِير','وَلِيّ','حَسَنَة','إِحْسَان','عَظِيم','سَمَٰوَٰت','يَوْم','قَالَ','ذَٰلِك']:
        print(w,translit(w))
