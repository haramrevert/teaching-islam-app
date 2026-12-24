#!/usr/bin/env python3
"""Writes assets/content/screens.json: which phone models have an OLED or an LCD screen.

    python3 tool/build_screen_list.py

The app ships this file, and phones with a connection fetch the newest copy from `main`
(lib/features/reading/screen_list.dart), so a merged change reaches them without an update.

To add a phone, put its marketing name in OLED or LCD below, exactly as in Google Play's
list of devices, which this script downloads to look up the model codes. Add only a screen
type you have seen in a source. A phone that is in neither list counts as OLED when Android
reports an always-on display.

Sources (December 2026): Wikipedia's Google Pixel comparison, Galaxy A and S series, Galaxy
Note 20, and OnePlus pages; samsung.com for the S26 and Z series; phonearena.com (Galaxy
A50, A25); smartprix.com and mophoneparts.com (other Galaxy A, Xiaomi, Redmi); GSMArena's
history of Xperia screens; the Nothing phone history on ironstike.github.io.
"""
import csv
import datetime
import io
import json
import os
import sys
import urllib.request

DEVICES = "https://storage.googleapis.com/play_public/supported_devices.csv"
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                   "assets", "content", "screens.json")

# Codes written by hand; "*" at the end means "starts with".
OLED_CODES = {
    # Every Pixel phone so far, but not the Pixelbook laptops; the tablets are in LCD_CODES, which is checked first.
    "google": ["Pixel", "Pixel *"],
    # All folding phones, then Galaxy S8 to S26 and Note8 to Note20 by code. By name, some
    # of these would also match older phones.
    "samsung": ["SM-F7*", "SM-F9*"] + [f"SM-{c}*" for c in (
        "G950 G955 G960 G965 G970 G973 G975 G977 G770 G980 G981 G985 G986 G988 G780 G781 "
        "G990 G991 G996 G998 S901 S906 S908 S911 S916 S918 S711 S921 S926 S928 S721 "
        "S931 S936 S937 S938 S942 S947 S948 "
        "N950 N960 N970 N971 N975 N976 N770 N980 N981 N985 N986 "
        "A155 A156 A165 A166 A175 A176 A225 A245 A253 A256 A266 A276 A315 A325 A336 A346 "
        "A356 A366 A376 A426 A505 A515 A526 A528 A536 A546 A556 A566 A576 A715 A725").split()],
}
LCD_CODES = {
    "google": ["Pixel Tablet", "Pixel C", "Pixel Slate"],
    # Galaxy A14 5G, A22 5G and A32 5G. The A22 and A32 without 5G are AMOLED.
    "samsung": ["SM-A146*", "SM-A226*", "SM-A326*"],
}

# Marketing names. The brand decides which maker the phone reports to Android.
OLED = {
    "oneplus": """OnePlus 8; OnePlus 8 5G; OnePlus 8 Pro; OnePlus 8T; OnePlus 9 5G; OnePlus 9 Pro 5G;
        OnePlus 9R; OnePlus 9RT 5G; OnePlus 10 Pro; OnePlus 10 Pro 5G; OnePlus 10R 5G; OnePlus 10T 5G;
        OnePlus Ace; OnePlus Nord; OnePlus Nord CE 5G; OnePlus Nord CE 2; OnePlus Nord N20 5G;
        OnePlus Nord 3 5G; OnePlus Nord 4; OnePlus Nord 5; Nord CE5""",
    "xiaomi": """MIX 3; MIX 4; Xiaomi MIX Fold; Xiaomi MIX Fold 2; Xiaomi MIX Fold 3; MI 10; Mi 10;
        Mi 10 Pro; Mi 11; Mi 11 Pro; Mi 11 Ultra; Xiaomi 12; Xiaomi 12 Pro; Xiaomi 12S Ultra;
        Xiaomi 13; Xiaomi 13 Pro; Xiaomi 13 pro; Xiaomi 13 Ultra; Xiaomi 14; Xiaomi 14 Pro;
        Xiaomi 14 Ultra; Xiaomi Civi; Xiaomi Civi 1S; Xiaomi civi2; Xiaomi civi 3; Redmi K20;
        Redmi K20 Pro; K30 PRO; K30 pro; Redmi K40; Redmi K40 Pro; Redmi K50; Redmi K50 Pro; Redmi K60;
        Redmi K60 Pro; Redmi K70; Redmi K70 Pro; Redmi Note 12; Redmi Note 12 Pro;
        Redmi Note 13; Redmi Note 13 Pro; Redmi Note 13 Pro+; Redmi Note 13 Pro+ 5G""",
    "sony": """Xperia XZ3; Xperia 1; Xperia 1 II; Xperia 1 III; Xperia 1 IV; Xperia 5; Xperia 5 II""",
    "nothing": """Nothing Phone (1); Nothing Phone (2); Nothing Phone (2a); Nothing Phone (2a) Plus;
        Nothing Phone (3); Nothing Phone (3a); Nothing Phone (3a) Pro; Nothing Phone (4a);
        Nothing Phone (4a) Pro; Phone (3a) Lite; CMF by Nothing Phone 1; CMF Phone 2 Pro""",
}
LCD = {
    "oneplus": """OnePlus Nord N10 5G; OnePlus Nord N100; OnePlus Nord N200 5G;
        OnePlus Nord CE 2 Lite 5G; OnePlus Nord CE 3 Lite 5G""",
    "xiaomi": """MIX; MIX 2; Redmi K30; Redmi Note 8; Redmi Note 8 Pro; Redmi Note 8 pro; Redmi Note 9;
        Redmi Note 9 Pro; Redmi 10; Redmi 10A; Redmi 10C; Redmi 12; Redmi 12C; Redmi 13; Redmi 13C""",
    "sony": """Xperia XZ2 Compact; Xperia XZ2 Premium""",
}
BRANDS = {
    "oneplus": {"oneplus"}, "xiaomi": {"xiaomi", "redmi"}, "sony": {"sony"},
    "nothing": {"nothing", "cmf by nothing"},
}


def main():
    with urllib.request.urlopen(DEVICES, timeout=60) as r:
        rows = [x for x in csv.reader(io.StringIO(r.read().decode("utf-16"))) if len(x) > 3]

    def codes(maker, names):
        found = []
        for name in (n.strip() for n in names.replace("\n", " ").split(";")):
            hits = {x[3] for x in rows if x[0].lower() in BRANDS[maker] and x[1] == name and x[3]}
            if not hits:
                sys.exit(f'{maker}: "{name}" is not in Google Play\'s list')
            found += hits
        return found

    result = {}
    for key, by_name, by_code in (("oled", OLED, OLED_CODES), ("lcd", LCD, LCD_CODES)):
        makers = {m: set(c) for m, c in by_code.items()}
        for maker, names in by_name.items():
            makers.setdefault(maker, set()).update(codes(maker, names))
        result[key] = {m: sorted(makers[m]) for m in sorted(makers)}
    for maker, lcd in result["lcd"].items():
        both = set(lcd) & set(result["oled"].get(maker, []))
        if both:
            sys.exit(f"{maker}: {sorted(both)} would be both OLED and LCD")
    data = {
        "note": "Written by tool/build_screen_list.py. Change that file, not this one.",
        "format": 1,
        "updated": datetime.date.today().isoformat(),
        **result,
    }
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)
        f.write("\n")
    print({k: {m: len(c) for m, c in v.items()} for k, v in result.items()})


if __name__ == "__main__":
    main()
