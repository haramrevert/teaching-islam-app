# Sounds and vibrations

Settings > Sounds and vibrations. Both are off until the learner switches them on, both
follow the phone's silent mode, and they play only when something was achieved. Code:
`lib/features/feedback/` and `FeedbackPlayer.kt`.

## Where the sounds come from

All 108 files in `assets/sounds/` are calculated by `tool/make_sounds.py`. No recording or
sample is used, so they fall under the app's own licence. To change one, change the script
and run it again; never edit a sound file.

| Set | Kind |
|---|---|
| Pen and paper, Tiles, Water | natural: sound like a thing |
| Wooden bars, Plucked string, Glass | resemble an instrument; hidden while *No music* is on (Settings > Sounds and pictures) |

## The moments

| Moment | Main hit at | What the vibration does |
|---|---|---|
| `topicPassed` | 0.15 s | one hit, a light tick when the next topic lights up |
| `topicRooted` | 0.15 s | softer and shorter |
| `goalReached` | 0.15 s | a hit and an answer |
| `branchPassed` | 0.15 s | a stronger hit, then small steps |
| `levelGained` | 2.4 s | small steps that grow, then the hit |
| `treeFinished` | 2.4 s | the same, and a second hit at 3.85 s |

A screen calls this once, when the moment's animation starts. It does nothing when both are off:

```dart
FeedbackScope.read(context)?.play(Moment.topicPassed);
```

If the animation's hit comes later than in the table, pass `hitAt` and everything shifts.
A failed check plays nothing. When several moments fall together, play only the biggest.

## What the choices rest on

| Finding | Source | What the app does |
|---|---|---|
| Of vibrations from 25 to 3,200 ms, about 400 ms felt most rewarding (943 people; 800 ms was not clearly different). About shopping, and Android only. | [Haptic Rewards, Journal of Consumer Research](https://academic.oup.com/jcr/article/52/5/1043/8120234) | Three of the four styles take roughly 300 to 450 ms around the hit. *Crisp* is one click, to compare |
| Clear, separate touches are better than a buzz; sound, picture and vibration should land together. | [Android haptics principles](https://developer.android.com/develop/ui/views/haptics/haptics-principles) | Built from the phone maker's own touches where the phone has them; simple phones get the rhythm without the rises |
| In a small game study (38 players), vibration improved the experience, but a lot was not clearly better than a little. | [Juicy Haptic Design](https://uwaterloo.ca/haptic-experience-lab/projects/juicy-haptic-design-vibrotactile-embellishments-can-improve) | Few moments, light patterns |
| People preferred tones whose overtones line up (over 250 students). | [McDermott and others, 2010](https://pmc.ncbi.nlm.nih.gov/articles/PMC2885564) | The instrument-like sets use simple tuning and a five-note scale |
| Softer upper overtones and slow beats were liked. | [Marjieh and others, 2024](https://pmc.ncbi.nlm.nih.gov/articles/PMC11258268) | Little energy above 4 kHz; *Glass* has a slow shimmer |
| Rising interface sounds were rated most positive in earlier work. | [Bhatara and others, 2026](https://dael.euracoustics.org/confs/fa2026/data/articles/000151.pdf) (introduction) | Notes rise as the tree grows |
| Natural sounds went with better mood and less stress, water most of all; the studies varied a lot, and are not about short effects. | [Buxton and others, 2021](https://pmc.ncbi.nlm.nih.gov/articles/PMC8040792) | Half the sets are natural |
| Added music lowered what people remembered from a lesson. | [Moreno and Mayer, 2000](https://tecfa.unige.ch/tecfa/teaching/methodo/Moreno_Mayer00.pdf) | Nothing plays while reading or answering |
| Winning sounds on losing spins made players overestimate their wins. | [University of Waterloo](https://uwaterloo.ca/news/what-does-winning-sound-you) | Silence after a failed check |

None of this shows what feels rewarding in this app. The owner's own reaction decides, and
the sets nobody likes can then be removed.
