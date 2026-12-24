"""Build assets/quran/ from MASAQ (Sawalha, Yagi, Alshargi, Hammo, Alshdaifat; CC BY 4.0).

    python3 tool/build_quran.py MASAQ.tsv

MASAQ.tsv is from https://data.mendeley.com/datasets/9yvrzxktmr (version 5). It gives every word
of the Quran, split into segments with grammar tags and an English gloss, but no roots. Roots come
from tool/quran_roots_reviewed.json, where each lesson root's word stems were matched by hand.

Writes:
  roots.json       the reviewed roots: their word forms with counts, and every occurrence
  verses.tsv       the vowelled text of every verse, as MASAQ gives it
  term_roots.json  the root of each glossary term
"""
import collections, csv, json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from translit import translit

SRC = sys.argv[1]
OUT = os.path.join(HERE, '..', 'assets', 'quran')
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
 'زول':'cease, move away',
 'عقل':'tie, hold back; reason, understand',
 'أيي':'sign, mark',
 'ذكر':'remember, mention; male',
 'غيب':'be absent, be hidden',
 'حجج':'aim for, set out to visit; argue, plead',
 'حول':'turn, change; year; around; power',
 'هجر':'leave, abandon; emigrate',
 'حزب':'group, party; portion',
 'جزأ':'part, portion',
 'خبر':'know well; news, report',
 'مدن':'settle; city',
 'مكك':'Mecca',
 'نفس':'self, soul; breath',
 'نصب':'set up, raise; share; toil',
 'ركن':'support, pillar; lean on',
 'سعي':'run, hurry; strive',
 'سور':'wall, enclosure; chapter; bracelet',
 'طرق':'knock, strike; road, way',
 'صوف':'wool',
 'وجب':'fall; be due, be necessary',
 'زكو':'grow, increase; be pure',
 'فرض':'cut, notch; appoint, make obligatory',
 'فقه':'understand',
 'حلل':'untie, loosen; be permitted; settle',
 'أمن':'be safe, trust; believe',
 'سلم':'be safe, sound; peace; submit',
 'كتب':'write, prescribe',
 'عود':'return',
 'ملك':'own, rule; king; angel',
 'نبأ':'news; inform; prophet',
 'قدر':'measure, determine; be able',
 'شرع':'way to water; path, law',
 'علم':'know; sign, mark',
 'فسق':'go out; transgress',
 'سوي':'be equal, level; straighten',
 'كبر':'be great, be old; be proud',
 'خرج':'go out',
 'متن':'be firm, strong; back',
 'صحف':'page, sheet; written leaves',
 'وصف':'describe',
 'شبه':'be like, resemble',
 'أول':'go back, return; first; interpret',
 'وتر':'single, odd; follow one after another',
 'شهر':'make known; month',
 'مسح':'wipe, stroke',
 'غسل':'wash',
 'جرر':'drag, pull',
 'خفف':'be light',
 'صلح':'be good, sound; put right',
 'حكم':'judge, rule; restrain; wisdom',
 'ندب':'call, summon to a task',
 'بوح':'disclose; be open, allowed',
 'سدل':'let hang down',
 'عزف':'play music; turn away from',
 'دفف':'side; frame drum',
 'خصر':'waist; shorten',
 'كره':'dislike; compel',
 'نفل':'extra gift, surplus',
 'ركع':'bow',
 'سجد':'bow down, prostrate',
 'قبض':'grasp, hold; withhold',
 'جنن':'cover, hide; jinn; garden; madness',
 'عور':'blind in one eye; flaw; what is exposed',
 'خمر':'cover; wine',
 'أمو':'slave woman',
 'علق':'hang, cling',
 'شرح':'open up, expand; explain',
 'جوز':'pass, cross; permit',
 'حوز':'gather, take possession; join',
 'فتح':'open; victory; judge',
 'فتي':'youth; give an opinion, explain',
 'رجأ':'put off, defer',
 'عزم':'resolve, be determined','ذكو':'slaughter in the lawful way','موت':'die; death',
 'نسب':'kinship, lineage','لقب':'nickname, title',
 'نكح':'marry','جبر':'compel; set (a broken bone)','طلق':'release, let go; set out','قوم':'stand, rise; set upright',
 'وزن':'weigh; balance','شفع':'intercede; make a pair',
 'كسب':'earn, acquire','عجز':'be unable, fall short; get out of reach','صغر':'be small; be brought low',
 'سهو':'be heedless, overlook','صدق':'be truthful; hold true; give in charity',
 'قرر':'settle, stay; acknowledge; be cool (of the eye)','لطف':'be gentle, fine, subtle',
 'نصص':'raise up; state plainly','هدي':'guide, lead the right way; give as a gift or offering',
 'برأ':'be free of, innocent; recover; create','خير':'be good; choose','خلق':'create, shape; character',
 'محن':'test, try','لفظ':'utter; cast out',
 'أفك':'lie; turn away, overturn','برد':'cold, cool; hail; cloak','بهل':'call down a curse; pray humbly','تمم':'be complete, finish',
 'ثمن':'price; eight','جدد':'new; renew; majesty; grandfather','جسم':'body, bulk','حشو':'stuffing, padding',
 'حكي':'tell, relate; imitate','حمي':'protect, guard; be hot; zeal','ختم':'seal, end, finish','خذل':'abandon, leave without help',
 'خلو':'be empty, alone; pass away','دجل':'cover; deceive, lie','درر':'flow abundantly; pearl; whip','ذنب':'sin, fault; tail',
 'ربح':'profit, gain','ربع':'four, a quarter','زني':'commit unlawful sex','زور':'visit; lie, falsehood; incline',
 'سبل':'way, road; dedicate for a cause','سكن':'be still, dwell; tranquillity','سلط':'power, authority','شعب':'people, nation; branch',
 'عبر':'cross; lesson; express, interpret','عطل':'be idle, empty; deprive','عير':'caravan; be ashamed','غفر':'forgive, cover',
 'قبب':'dome','قرع':'knock, strike; draw lots','قرن':'join, link; generation; horn','قمر':'moon; gamble',
 'قوف':'follow tracks','كهن':'soothsay','نبط':'draw out (water); find out','نزل':'descend, send down; lodging',
 'نشر':'spread; raise the dead','نفر':'flee, shun; go out; group','نقب':'pierce; explore; chief; virtue','همم':'intend, be concerned; care',
 'ورق':'leaves; silver coin; paper','وفد':'come as a delegation','يسر':'be easy; ease; gambling',
 'أجر':'reward, wage; hire','أرش':'compensation for an injury; sow discord','ألو':'swear an oath; fall short','أمر':'command; matter, affair',
 'بلغ':'reach; convey; come of age','بين':'between; be clear, explain','ثني':'two; fold; except, repeat','حصر':'surround, confine, hold back',
 'حضن':'embrace, hold in the arms; care for','ختن':'circumcise; in-law','خلع':'take off, remove','خمس':'five, a fifth',
 'دبر':'back; turn away; manage, plan; ponder','دبغ':'tan (a hide)','رشد':'be rightly guided; mature judgement','رضع':'suckle, nurse',
 'رقي':'climb, ascend; charm, incantation','ركز':'fix in the ground; buried treasure; faint sound','رهن':'pledge, security','روح':'spirit; wind; rest; go in the evening',
 'روي':'tell, transmit a report; quench thirst','زرع':'sow, grow crops','سبق':'precede, outstrip, race','ستر':'cover, veil, hide',
 'سقي':'give to drink, water','صيد':'hunt, catch; game','ضحو':'forenoon; be exposed to the sun; sacrifice','ضرب':'strike; travel; set forth (a parable)',
 'ضمن':'guarantee, be liable','عقق':'split; be undutiful to parents; sacrifice for a newborn','عكف':'stay devoted, keep to a place','عمم':'be general, include all; paternal uncle',
 'عهد':'covenant, pledge; know, charge','عول':'deviate, be unjust; scale down; support a family','غصب':'take by force','غنم':'sheep; take as spoils',
 'فرش':'spread out; bed, carpet','قلل':'be few, little; lift','قيد':'fetter, bind; restrict','كتم':'conceal, keep secret',
 'كسف':'eclipse; piece, fragment','كفأ':'be equal, match','كفل':'take charge of, guarantee; share','لعن':'curse',
 'لغو':'speak idly; vain talk, nonsense','لقط':'pick up, find','مهر':'dower; be skilled','نجس':'be impure',
 'نجو':'be saved, escape; speak in private','نذر':'vow; warn','نوب':'turn back (to God); take the place of','ودع':'leave, entrust, deposit',
 'وزر':'burden, sin; help, minister','وصي':'enjoin, bequeath','وقت':'time, appointed time or place','وقذ':'beat to death',
 'وكل':'entrust, rely on','وهب':'give, grant','يتم':'be orphaned','يمن':'right hand; oath; blessing',
 'صفف':'row, line up','ظهر':'back; appear; overcome; support; noon','شرط':'sign, condition','طعن':'pierce, thrust; attack in words',
 'وبأ':'be struck by an epidemic','رحل':'travel; saddle, baggage','نكر':'not know, deny; disapprove','غرب':'go away; set (of the sun); west; strange',
 'رسم':'trace, mark; draw','نقط':'dot, drop','صنف':'kind, sort; arrange by kinds','سحر':'enchant, bewitch; early dawn',
 'عدد':'count, number; prepare','عدو':'run; go beyond, transgress; be hostile','طوع':'obey; be able; volunteer','خيل':'imagine, seem; horses; pride',
 'عين':'eye; spring; see; specify','قعد':'sit, stay behind','عرض':'width; present, show; turn away','منع':'prevent, withhold, protect',
 'أذن':'permit; listen; announce; ear','كنز':'hoard, treasure','كسو':'clothe, cover','حجر':'stone; forbid, restrict; lap, care',
 'حمل':'carry, bear; be pregnant','فضل':'surplus; grace, favour; prefer','جذر':'root, stem','صبأ':'leave one religion for another',
 'كلف':'burden, charge with a task','وجه':'face; direction; turn towards','فني':'pass away, perish','بقي':'remain, last',
 'سكر':'be drunk; intoxicant; shut','شطح':'go far, stray; overflow','سفر':'travel; unveil, shine; book; scribe','وقع':'fall, happen; sign',
 'نظر':'look, consider; wait; grant respite','فرج':'gap, opening; relief; private parts',
 'غوث':'call for help; relieve','عرب':'Arabs, Arabic; speak clearly','حور':'whiteness, white-eyed; return; talk back and forth','زقم':'gulp down; the tree zaqqum',
 'خلد':'last for ever, remain','حقب':'long period, age','نفق':'spend; tunnel; be hypocritical','سقف':'roof',
 'فلت':'slip away, escape','هفت':'fall down, collapse; rush into','قدم':'precede, send ahead; foot; old','نطق':'speak, utter',
 'برهن':'proof, demonstration','كثر':'be many, abundant','بتر':'cut off','قسم':'divide, share; swear',
 'غلو':'exceed bounds, go too far; be high in price','فرق':'separate, divide; group','ملل':'religion, creed; dictate; tire of','قول':'say, speak',
 'كرم':'be noble, generous; honour','سمع':'hear, listen','وسل':'seek a way, means','رود':'want, intend; seek',
 'شيخ':'old man; elder','خرق':'tear, pierce; invent falsely','سلسل':'chain',
 'كشف':'uncover, remove','شمل':'include, contain; left side; character','حسب':'count, reckon; think; suffice','ظلم':'wrong, oppress; be dark',
 'دعو':'call, invite; pray; claim','رفض':'reject, abandon',
 'عوذ':'seek refuge, protection','قنت':'be humbly obedient; stand long in prayer','كرس':'seat, footstool; base','صمد':'turn to; be solid, lasting',
 'جلب':'bring, drive along; outer garment','هدن':'be calm; make a truce','أدب':'manners, discipline; invite to a meal','روض':'meadow, garden; train, tame',
 'ذمم':'blame; protection, pledge','جنز':'bier; carry the dead','لقن':'grasp quickly; prompt, teach by dictation','نوح':'wail, lament',
 'عزي':'console; trace back to; be patient','خصص':'single out; poverty, gap','مثل':'be like; example; make an example of, mutilate','رجح':'outweigh, prefer',
 'وقف':'stand, stop; hold back; endow','وقي':'guard, protect oneself; fear God','حلق':'shave; ring, circle','درس':'study; wear away',
 'أصل':'root, origin; late afternoon','بدع':'make something new, originate','بغي':'seek, desire; transgress, rebel','بيع':'sell; pledge (by striking hands)',
 'تبع':'follow','ترجم':'translate, interpret','توب':'turn back, repent; relent','جرح':'wound; commit, acquire',
 'جزي':'repay, reward; suffice; tax','جنب':'side; keep away from; ritual impurity','جهل':'not know; act ignorantly','حجم':'cup (draw blood); size',
 'حدد':'limit, boundary; sharpen; iron; oppose','حرف':'edge, side; letter; turn aside, distort','حصن':'fortify, protect; be chaste, married','حنف':'incline; turn to the true faith',
 'حوج':'need','خطب':'address, speak; propose marriage; a grave matter','درك':'reach, overtake, catch up with; lowest depth','ذبح':'slaughter, sacrifice',
 'ربو':'grow, increase; a hill; usury','ردد':'return, send back; reject; turn away','رقق':'be thin, fine; slavery; parchment','سأل':'ask, request',
 'سبب':'cause, means, rope; insult','سبي':'take captive','سري':'travel by night; a stream','سير':'travel, go; way of life',
 'شذذ':'be rare, stray from the group','شرك':'share, be a partner; associate partners with God','شور':'consult; point, indicate','صحح':'be sound, healthy, correct',
 'صرف':'turn away, avert; turn about, vary','صعد':'go up, climb; high ground, soil','صنم':'idol','ضبط':'hold firmly, be exact',
 'ضرر':'harm; distress, necessity','ضعف':'be weak; double, multiply','طبق':'layer, stage; fit one on another','عجم':'speak unclearly; non-Arab',
 'عرج':'ascend; limp','عرف':'know, recognise; what is known and good; custom','عزر':'support, honour; punish','عشر':'ten; live together, kin',
 'عصب':'bind; a band of people; distress','علل':'be ill; cause, flaw','عمد':'pillar; intend, do on purpose','عمر':'live long; build, inhabit; visit (ʿumra)',
 'غرر':'deceive, delude; risk','غزو':'go out to raid or fight','فتن':'test, try; tempt; strife','فدي':'ransom',
 'فيأ':'return; shade; spoils','قبل':'before; face; accept','قصص':'tell, narrate; follow a track; retaliate','كعب':'ankle; cube; the Kaaba',
 'نسأ':'postpone, delay; staff','نسخ':'copy; abrogate, cancel','نشز':'rise up; rebel','نصر':'help, support; victory',
 'نظم':'string together, arrange','هلل':'new moon; raise the voice; dedicate','وثق':'trust; bind firmly; covenant','وحي':'reveal, inspire; sign by a gesture',
 'ودي':'blood money; valley','وضع':'put down, place; give birth; invent','وطأ':'tread on; agree with; prepare',
}
# Glossary term -> root. Only roots in quran_roots_reviewed.json may appear here.
TERM_ROOTS = {
 'adala':'عدل','ahruf':'حرف','akhbari':'خبر','al-amin':'أمن','alaq':'علق','ansar':'نصر','asabiyya':'عصب','ashura':'عشر','bay':'بيع','baya':'بيع','bida':'بدع','bughat':'بغي','dabt':'ضبط','daif':'ضعف','daruriyyat':'ضرر','dhabih':'ذبح','diya':'ودي','fay':'فيأ','fidya':'فدي','fitna':'فتن','gharar':'غرر','ghusl':'غسل','hadd':'حدد','hajiyyat':'حوج','hanif':'حنف','hasan':'حسن','hayd':'حيض','hijama':'حجم','hikma':'حكم','hilal':'هلل','ijaz':'عجز','illa':'علل','ishara':'شور','isra':'سري','istitaba':'توب','jahiliyya':'جهل','jami-hadith':'جمع','janaba':'جنب','jarh':'جرح','jizya':'جزي','jumua':'جمع','kaaba':'كعب','khilafa':'خلف','khutba':'خطب','maghazi':'غزو','mamluk':'ملك','mansukh':'نسخ','masala':'سأل','mawali':'ولي','mawdu':'وضع','mawla':'ولي','mihna':'محن','miraj':'عرج','muhajirun':'هجر','muhkam':'حكم','muhsan':'حصن','mujam':'عجم','mukatab':'كتب','mulk':'ملك','musnad':'سند','mustadrak':'درك','mutamad':'عمد','mutashabih':'شبه','muwaththaq':'وثق','muwatta':'وطأ','nasi':'نسأ','nasikh':'نسخ','naskh':'نسخ','nazm':'نظم','nifas':'نفس','nushuz':'نشز','qibla':'قبل','qisas':'قصص','qiwama':'قوم','qur':'قرأ','quraniyyun':'قرأ','radd':'ردد','raja':'رجع','riba':'ربو','ridda':'ردد','riqq':'رقق','sabb':'سبب','sabi':'سبي','sahih':'صحح','said':'صعد','sanam':'صنم','sarfa':'صرف','shadhdh':'شذذ','shadhdh-qiraa':'شذذ','shirk':'شرك','shubha':'شبه','shura':'شور','sira':'سير','sunan':'سنن','tabaqat':'طبق','tabiun':'تبع','tadil':'عدل','tahkim':'حكم','tahsiniyyat':'حسن','tarjama':'ترجم','tazir':'عزر','umma':'أمم','umra':'عمر','urf':'عرف','usuli':'أصل','wahy':'وحي',
 'tahrif':'حرف','muawwidhatan':'عوذ','qunut':'قنت','khamr':'خمر','kursi':'كرس','samad':'صمد','jilbab':'جلب',
 'qada-decree':'قضي','jabr':'جبر','kasb':'كسب','tafwid-delegation':'فوض','mujiza':'عجز','saghira':'صغر','sahw':'سهو','ihsan':'حسن',
 'tasdiq':'صدق','iqrar':'قرر','kufr':'كفر','lutf':'لطف','hujja':'حجج','nass':'نصص','mahdi':'هدي','baraa':'برأ','ikhtiyar':'خير',
 'makhluq':'خلق','muhdath':'حدث','lafz':'لفظ','jihad':'جهد','siyar':'سير','istirqaq':'رقق','aman':'أمن','hudna':'هدن',
 'khuluq':'خلق','adab':'أدب','riyada':'روض','salam':'سلم','dhimmi':'ذمم','dhimma':'ذمم','janaza':'جنز','talqin':'لقن','shahid':'شهد',
 'niyaha':'نوح','taziya':'عزي','mukataba':'كتب','khasais':'خصص','ghazwa':'غزو','sariyya':'سري','muthla':'مثل','jam-of-hadith':'جمع',
 'tarjih':'رجح','tawaqquf':'وقف','waqf':'وقف','taqiyya':'وقي','takhrij':'خرج','halqa':'حلق','madrasa':'درس',
 'akhbari-reports':'خبر','mukashafa':'كشف','shamail':'شمل','hisba':'حسب','mazalim':'ظلم','kharaj':'خرج','rafida':'رفض','hudud':'حدد','dua':'دعو',
 'takfir':'كفر','istighatha':'غوث','muarrab':'عرب','irab':'عرب','hakimiyya':'حكم','janna':'جنن','hur':'حور','zaqqum':'زقم',
 'al-araf':'عرف','mathal':'مثل','khulud':'خلد','ahqab':'حقب','tawwabun':'توب','munafiq':'نفق','al-jabr-algebra':'جبر','saqifa':'سقف',
 'falta':'فلت','tahafut':'هفت','qidam':'قدم','juziyyat':'جزأ','mantiq':'نطق','burhan':'برهن','sahifa':'صحف','kawthar':'كثر',
 'abtar':'بتر','qasam':'قسم','ghulat':'غلو','muwahhidun':'وحد','firqa':'فرق','milla':'ملل','maqalat':'قول','tawassul':'وسل',
 'karama':'كرم','sama':'سمع','murid':'رود','shaykh':'شيخ','bayah':'بيع','khirqa':'خرق','silsila':'سلسل',
 'adhan':'أذن','kanz':'كنز','dai':'دعو','fidai':'فدي','kiswa':'كسو','hijr-kaaba':'حجر','mahmal':'حمل','fadail-al-buldan':'فضل',
 'jadhr':'جذر','sabiun':'صبأ','dawa-call':'دعو','taklif':'كلف','ruya':'رأي','idrak':'درك','muqabala':'قبل','jiha':'وجه',
 'maqam':'قوم','hal':'حول','fana':'فني','baqa':'بقي','sukr':'سكر','shath':'شطح','safir':'سفر','tawqi':'وقع','intizar':'نظر','faraj':'فرج',
 'ahzab':'حزب','suffa':'صفف','zihar':'ظهر','qadi':'قضي','shurta':'شرط','taun':'طعن','waba':'وبأ','adwa':'عدو','rihla':'رحل',
 'adab-literature':'أدب','maqama':'قوم','idda':'عدد','shira':'شرع','munkar':'نكر','gharib':'غرب','rasm':'رسم','naqt':'نقط','tawqifi':'وقف',
 'musannaf':'صنف','asl-hadith':'أصل','tathir':'أثر','ikhtiyar-act':'خير','istitaa':'طوع','sabab-cause':'سبب','sihr':'سحر','takhyil':'خيل',
 'mawquf':'وقف','ayn':'عين','qaada':'قعد','istirad':'عرض','muayyan':'عين','mawani':'منع','ikrah':'كره','ghali':'غلو','nasibi':'نصب',
 'nafaqa':'نفق','saghar':'صغر','muahad':'عهد','raqiq':'رقق','istibra':'برأ','tadbir':'دبر','arsh':'أرش','ghurra':'غرر','qasama':'قسم',
 'rada':'رضع','kafaa':'كفأ','mahr':'مهر','bayyina':'بين','mudaraba':'ضرب','sharika':'شرك','hila':'حول','faraid':'فرض','asaba':'عصب',
 'awl':'عول','radd-inheritance':'ردد','raja-divorce':'رجع','tahlil':'حلل','khul':'خلع','firash':'فرش','hadana':'حضن','ihdad':'حدد','ila':'ألو',
 'lian':'لعن','nasib':'نصب','zuhur':'ظهر','kitman':'كتم','fida':'فدي','amr':'أمر','amm':'عمم','khass':'خصص','mutlaq':'طلق',
 'majaz':'جوز','udhiya':'ضحو','aqiqa':'عقق','takbir':'كبر','timthal':'مثل','ihram':'حرم','miqat':'وقت','tamattu':'متع','yamin':'يمن',
 'laghw':'لغو','nadhr':'نذر','riwayatan':'روي','sayd':'صيد','muallam':'علم','waqidh':'وقذ','rahn':'رهن','kafala':'كفل','hawala':'حول',
 'hajr':'حجر','ijara':'أجر','muzaraa':'زرع','musaqat':'سقي','mawat':'موت','naqd':'نقض','wazir':'وزر','muhtasib':'حسب','takhsis':'خصص',
 'muqayyad':'قيد','istithna':'ثني','khums':'خمس','ghanima':'غنم','rikaz':'ركز','wasiyya':'وصي','ghasb':'غصب','wadia':'ودع','luqata':'لقط',
 'shufa':'شفع','daman':'ضمن','ihsar':'حصر','niyaba':'نوب','wala':'ولي','najasa':'نجس','qulla':'قلل','dibagh':'دبغ','istinja':'نجو',
 'eid':'عود','kusuf':'كسف','istisqa':'سقي','witr':'وتر','tarawih':'روح','duha':'ضحو','istikhara':'خير','taarud':'عرض','itikaf':'عكف',
 'iqama':'قوم','tarji':'رجع','sutra':'ستر','hiba':'وهب','umra-gift':'عمر','masbuq':'سبق','yatim':'يتم','bulugh':'بلغ','rushd':'رشد',
 'tawakkul':'وكل','ruqya':'رقي','khitan':'ختن','azl':'عزل','salam-sale':'سلم',
 'khatma':'ختم','tamima':'تمم','zina':'زني','ifk':'أفك','ghiba':'غيب','khidhlan':'خذل','tawba':'توب','anfal':'نفل','sakina':'سكن',
 'mubahala':'بهل','istinbat':'نبط','mitlaq':'طلق','waqifa':'وقف','warraq':'ورق','ayyarun':'عير','manaqib':'نقب','kahin':'كهن','wafd':'وفد',
 'dirra':'درر','zahiri':'ظهر','umran':'عمر','nushra':'نشر','thamaniyya':'ثمن','murabaha':'ربح','tamin':'أمن','maysir':'يسر','qimar':'قمر',
 'sabaq':'سبق','muhallil-race':'حلل','harim-land':'حرم','hima':'حمي','wakala':'وكل','sulh':'صلح','iqrar-court':'قرر','qarina':'قرن','qaif':'قوف',
 'qura':'قرع','tahkim-court':'حكم','taqrir':'قرر','tajsim':'جسم','tatil':'عطل','nuzul-descent':'نزل','tabligh':'بلغ','hamm':'همم','tanfir':'نفر',
 'dhanb':'ذنب','istighfar':'غفر','hashwiyya':'حشو','muwalat':'ولي','tawalli':'ولي','tabarri':'برأ','wuquf':'وقف','dajjal':'دجل','al-qaim':'قوم',
 'qadariyya':'قدر','ahd':'عهد','khalwa':'خلو','arbainiyya':'ربع','ziyara':'زور','qubba':'قبب','mashhad':'شهد','musabbala':'سبل','lafziyya':'لفظ',
 'ibara':'عبر','hikaya':'حكي','muqassira':'قصر','mufawwida':'فوض','mustadaf':'ضعف','imtihan':'محن','mudabbar':'دبر','sultan':'سلط','shuubiyya':'شعب',
 'muallaqat':'علق','burda':'برد','mujaddid':'جدد',
 'nikah':'نكح','ijbar':'جبر','nasab':'نسب','nisba':'نسب','laqab':'لقب','talaq':'طلق','qiyama':'قوم','mizan':'وزن','shafaa':'شفع',
 'azima':'عزم','dhakat':'ذكو','mayta':'موت',
 'adl':'عدل','ahad':'وحد','amal-ahl-al-madina':'عمل','aqeedah':'عقد','athar':'أثر','athari':'أثر','batin':'بطن',
 'bila-kayf':'كيف','hadath':'حدث','hadith':'حدث','haram':'حرم','ihtiyat':'حوط','ijma':'جمع','ijtihad':'جهد',
 'ilah':'أله','imam':'أمم','imama':'أمم','isma':'عصم','isnad':'سند','istihada':'حيض','istihsan':'حسن',
 'jam':'جمع','jamaa':'جمع','kaffara':'كفر','kalam':'كلم','khalifa':'خلف','madhab':'ذهب','mahram':'حرم',
 'marja':'رجع','masum':'عصم','mujtahid':'جهد','mursal':'رسل','mut-a':'متع','mutazili':'عزل','naqid':'نقض',
 'qada':'قضي','qasr':'قصر','qiraat':'قرأ','qiyas':'قيس','quran':'قرأ','rasul':'رسل','ray':'رأي',
 'sahaba':'صحب','salat':'صلو','sawm':'صوم','shahada':'شهد','shia':'شيع','sunna':'سنن','tafsir':'فسر',
 'tafwid':'فوض','tamadhhub':'ذهب','taqlid':'قلد','tawhid':'وحد','tayammum':'يمم','walaya':'ولي','wali':'ولي',
 'wudu':'وضأ','zawal':'زول',
 'allah':'أله',
 'ama':'أمو',
 'amin':'أمن',
 'aql':'عقل',
 'awra':'عور',
 'aya':'أيي',
 'ayah':'أيي',
 'daff':'دفف',
 'dhikr':'ذكر',
 'fard':'فرض',
 'fasiq':'فسق',
 'fatiha':'فتح',
 'fatwa':'فتي',
 'fiqh':'فقه',
 'ghasl':'غسل',
 'ghayb':'غيب',
 'ghayba':'غيب',
 'hajj':'حجج',
 'halal':'حلل',
 'hawl':'حول',
 'hawza':'حوز',
 'hijra':'هجر',
 'hizb':'حزب',
 'hukm':'حكم',
 'ijaza':'جوز',
 'iman':'أمن',
 'irja':'رجأ',
 'islam':'سلم',
 'istiwa':'سوي',
 'jarr':'جرر',
 'jinn':'جنن',
 'juz':'جزأ',
 'kabira':'كبر',
 'khabar':'خبر',
 'khawarij':'خرج',
 'khimar':'خمر',
 'khuff':'خفف',
 'kutub':'كتب',
 'maad':'عود',
 'maazif':'عزف',
 'madani':'مدن',
 'makki':'مكك',
 'makruh':'كره',
 'malaika':'ملك',
 'malak':'ملك',
 'mandub':'ندب',
 'mash':'مسح',
 'mashhur':'شهر',
 'maslaha':'صلح',
 'matn':'متن',
 'muallaq':'علق',
 'mubah':'بوح',
 'mufti':'فتي',
 'mukhtasar':'خصر',
 'mushaf':'صحف',
 'mutawatir':'وتر',
 'nabi':'نبأ',
 'nafl':'نفل',
 'nafs':'نفس',
 'nasb':'نصب',
 'nisab':'نصب',
 'nubuwwa':'نبأ',
 'qabd':'قبض',
 'qadar':'قدر',
 'rakah':'ركع',
 'rukn':'ركن',
 'ruku':'ركع',
 'sadl':'سدل',
 'say':'سعي',
 'sharh':'شرح',
 'sharia':'شرع',
 'sifat':'وصف',
 'sujud':'سجد',
 'sura':'سور',
 'surah':'سور',
 'tariqa':'طرق',
 'tasawwuf':'صوف',
 'tashbih':'شبه',
 'tawil':'أول',
 'ulama':'علم',
 'wajib':'وجب',
 'zakat':'زكو',
}
VERB = {'PV', 'IV', 'CV', 'PV_PASS', 'IV_PASS'}
# Segments that may sit on a form shown as the word itself (no attached "and", "the", "his"...).
BARE = re.compile(r'^(IMPERF_PREF|SUBJ_PRON|NSUFF_.*|CASE_.*|None|NOON_.*)$')
SHORT = 'ًٌٍَُِ'

reviewed = json.load(open(os.path.join(HERE, 'quran_roots_reviewed.json'), encoding='utf8'))['roots']
for t, r in TERM_ROOTS.items():
    assert r in reviewed and r in MEANINGS, (t, r)

# A few words sit under the wrong word number in MASAQ, so that a verse would be shown
# with a word missing (checked against the Tanzil text). Each is moved to its own number:
# (sura, verse, MASAQ's number, MASAQ's written word) -> the right number.
MOVED = {
    (20, 94, 4, 'أم'): 2,  # yabna'umma
    (20, 94, 4, 'لا'): 3,  # la
    (20, 94, 5, 'تأخذ'): 4,  # ta'khudh
    (37, 102, 18, 'أبت'): 17,  # ya abati
    (40, 38, 5, 'قوم'): 4,  # ya qawmi
}
# The vowelled text of those words, spelled as MASAQ spells them elsewhere.
WORD_TEXT = {
    (20, 94, 3): 'لَا',
    (20, 94, 4): 'تَأْخُذْ',
    (37, 102, 17): 'يَاأَبَتِ',
    (40, 38, 4): 'يَاقَوْمِ',
}

words = collections.OrderedDict()
with open(SRC, encoding='utf8') as f:
    rows = csv.reader(f, delimiter='\t')
    head = next(rows)
    assert head[:6] == ['ID', 'Sura_No', 'Verse_No', 'Word_No', 'Segment_No', 'Word'], head
    for p in rows:
        s, a, w = int(p[1]), int(p[2]), int(p[3])
        w = MOVED.get((s, a, w, p[6]), w)
        words.setdefault((s, a, w), []).append(p)
for key, text in WORD_TEXT.items():
    assert key in words, key
    words[key] = [[*p[:5], text, *p[6:]] for p in words[key]]
words = collections.OrderedDict(sorted(words.items()))



def parts_of(segs):
    """For each segment, which of the written words filed under one number it belongs to."""
    out, n = [], -1
    for i, p in enumerate(segs):
        if i == 0 or p[6] != segs[i - 1][6]:
            n += 1
        out.append(n)
    return out


# Occurrences point at the word's place in the verse as shown, not at MASAQ's number:
# MASAQ skips a number where it writes two words as one (ḥaythumā, aynamā, lawmā), and
# gives one number to a few pairs written apart (mā dumta, lā jarama, yā Hāmān).
verses = collections.defaultdict(list)
place = {}
for (s, a, w), segs in words.items():
    first = len(verses[(s, a)]) + 1
    tokens = segs[0][5].split()
    verses[(s, a)].extend(tokens)
    parts = parts_of(segs)
    for i, k in enumerate(parts):
        place[(s, a, w, i)] = first + (k if len(tokens) == parts[-1] + 1 else 0)


def skeleton(text):
    """Letters only, without vowels or the letters MASAQ writes in more than one way."""
    text = re.sub('[\u064b-\u0652\u0670 اأإآءؤئ]', '', text)
    return text.replace('ى', '').replace('ة', 'ت')


# Every word shown must hold all the words MASAQ files under it, or a verse loses a word.
for key, segs in words.items():
    parts = []
    for p in segs:
        if not parts or p[6] != parts[-1]:
            parts.append(p[6])
    assert skeleton(''.join(parts)) == skeleton(segs[0][5]), ('word text', key, parts)

LATIN = {'W': 'و', 'B': 'ب', 'L': 'ل', 'M': 'م', 'Lا': 'لا'}
MARKS = set('\u064b\u064c\u064d\u064e\u064f\u0650\u0651\u0652\u0670')


def letters(word):
    """Split a vowelled word into letters, each with the marks written on it."""
    out = []
    for ch in word:
        if ch in MARKS and out:
            out[-1] += ch
        else:
            out.append(ch)
    return out


def strip_clitics(segs):
    """The word without attached particles in front ("and", "the", "for") or pronouns behind
    ("his", "them"), when MASAQ's segments line up with the written letters; else the word."""
    word = segs[0][5]
    ls = letters(word)
    stem_at = next(i for i, x in enumerate(segs) if x[9] == 'Stem')
    # A few segments are written with Latin letters (W, B, L, M) in MASAQ.
    lead = [LATIN.get(x[7], x[7]) for x in segs[:stem_at]
            if not x[8].startswith(('IV', 'IMPERF', 'CV')) and x[7] not in ('None', '(null)')]  # keep the verb's own prefix (ya-, ta-, u-)
    plain = ''.join(l[0] for l in ls)
    if not plain.startswith(''.join(lead)):
        return word
    front = sum(len(x) for x in lead)
    noun = segs[stem_at][8] not in VERB
    tail = [x for x in segs[stem_at + 1:]
            if x[8].startswith(('OBJ_PRON', 'POSS_PRON', 'PRON_', 'PROTECT_NUN'))
            or (noun and x[8] == 'SUBJ_PRON')]  # MASAQ tags "my" on a few nouns as SUBJ_PRON
    back = sum(len(x[7]) for x in tail)
    if back and not plain.endswith(''.join(x[7] for x in tail)):
        return word
    ls = ls[front:len(ls) - back]
    if not ls:
        return word
    if front and '\u0652' in ls[0]:
        ls.insert(0, 'ا')  # hamzat al-wasl, dropped in writing after a particle
    if lead and lead[-1] == 'ال' and '\u0651' in ls[0]:
        ls[0] = ls[0].replace('\u0651', '')  # the sun letter's doubling belongs to "al-"
    if back:
        last, prev = ls[-1], (ls[-2] if len(ls) > 1 else '')
        if last == 'و' and '\u064f' in prev:
            ls.append('ا')  # the plural verb's alif, written only at the end
        elif last[0] == 'ت' and any(x[8] == 'NSUFF_FEM_SG' for x in segs):
            ls[-1] = 'ة' + last[1:]  # ta marbuta before a pronoun is written ta
        elif (last == 'ا' and '\u064e' in prev and prev[0] not in 'ءأآي'
              and segs[stem_at + 1] in tail):
            ls[-1] = 'ى'  # alif maqsura before a pronoun is written alif
    return ''.join(ls)


def rule_matches(rule, seg):
    if seg[7] != rule['stem']:
        return False
    if 'tags' in rule and seg[8] not in rule['tags']:
        return False
    if 'gloss' in rule and not re.search(rule['gloss'], seg[18]):
        return False
    if 'word' in rule and not re.search(rule['word'], seg[5]):
        return False
    return True


out = {}
used = collections.Counter()
for root, rules in reviewed.items():
    groups = collections.OrderedDict()  # (stem, kind) -> {'n', 'bare', 'all'}
    occ = []
    for (s, a, w), segs in words.items():
        for i, seg in enumerate(segs):
            if seg[9] != 'Stem':
                continue
            hit = next((i for i, r in enumerate(rules) if rule_matches(r, seg)), None)
            if hit is None:
                continue
            used[(root, hit)] += 1
            kind = 'verb' if seg[8] in VERB else seg[8]
            g = groups.setdefault((seg[7], kind, hit), {'n': 0, 'bare': collections.Counter(),
                                                        'all': collections.Counter()})
            g['n'] += 1
            bare = all(x[9] == 'Stem' or BARE.match(x[8]) for x in segs)  # nothing attached
            # Prefer a bare occurrence, with no ending, and the perfect for verbs, as
            # dictionaries list them.
            plain = all(x[9] != 'Suffix' or x[8].startswith(('CASE_', 'NSUFF_'))
                        or x[7] in ('None', '(null)') for x in segs)
            shown = 'اللَّه' if seg[7] == 'له' else strip_clitics(segs)
            g['all'][(seg[8] == 'PV', plain and (bare or shown != segs[0][5]), shown)] += 1
            occ.append(f'{s}:{a}:{place[(s, a, w, i)]}')
            break
    forms = []
    for (stem, kind, _), g in sorted(groups.items(), key=lambda kv: -kv[1]['n']):
        pool = g['all']
        word = max(pool.items(), key=lambda kv: (kv[0][0], kv[0][1], kv[1]))[0][2]
        word = re.sub('\u064c$|\u064d$', '', word)  # tanwin is never part of the form
        if kind != 'verb':
            word = re.sub('\u064bا$|ا\u064b$', '', word).rstrip(SHORT)  # drop the case ending
        # The alif after a plural verb's -ū is not pronounced.
        spoken = word[:-1] if word.endswith('\u064fوا') or word.endswith('وا') else word
        t = translit(spoken)
        same = next((f for f in forms if f[1] == t), None)
        if same:
            same[2] += g['n']
        else:
            forms.append([word, t, g['n']])
    forms.sort(key=lambda f: -f[2])
    out[root] = {'t': '-'.join(ROOT_T.get(c, c) for c in root), 'm': MEANINGS[root],
                 'forms': forms, 'occ': ' '.join(occ)}

for root, rules in reviewed.items():
    for i, r in enumerate(rules):
        assert used[(root, i)], f'rule matched nothing: {root} {r}'

meta = {
    'source': 'MASAQ, Morphologically-Analyzed and Syntactically-Annotated Quran dataset, version 5 '
              '(Majdi Sawalha, Sane Yagi, Faisal Alshargi, Bassam Hammo, Abdallah Alshdaifat), '
              'CC BY 4.0. https://data.mendeley.com/datasets/9yvrzxktmr. Changed: roots were matched '
              'to word stems by hand for this app, and the data was reshaped.',
    'note': 'Built by tool/build_quran.py. Transliteration of forms is generated; '
            'root meanings are general senses written for the app.',
    'words': len(words),
}
os.makedirs(OUT, exist_ok=True)
with open(f'{OUT}/roots.json', 'w', encoding='utf8') as f:
    json.dump({**meta, 'roots': out}, f, ensure_ascii=False, separators=(',', ':'))
    f.write('\n')
with open(f'{OUT}/verses.tsv', 'w', encoding='utf8') as f:
    for (s, a), ws in sorted(verses.items()):
        f.write(f'{s}\t{a}\t{" ".join(ws)}\n')
with open(f'{OUT}/term_roots.json', 'w', encoding='utf8') as f:
    json.dump({'roots': dict(sorted(TERM_ROOTS.items()))}, f, ensure_ascii=False, indent=1)
    f.write('\n')
print(len(words), 'words', len(out), 'roots', len(verses), 'verses')
for root, r in out.items():
    print(root, r['t'], len(r['occ'].split()) if r['occ'] else 0,
          ' | '.join(f'{a} {t} {n}' for a, t, n in r['forms']))
