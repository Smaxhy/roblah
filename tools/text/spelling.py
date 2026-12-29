#!/usr/bin/env python3
"""ONE SPELLING (American) in every text a player reads.

	python3 tools/text/spelling.py            what is still spelled the British way (tests/spelling_check.py runs this)
	python3 tools/text/spelling.py --fix      and puts it right, in src, tests and tools alike (so what a check looks
	                                          for changes along with the text it looks for)

Only what stands between quotes is read, and only prose: a string with a space in it. An id ("licence", "harbour",
"grey_wolf") keeps its letters whatever they are: lives that people saved are full of them. LISTS below are strings
with spaces that hold ids; WORDS are single words that are shown.
"""
import os, re, sys

PAIRS = """
licence license|licences licenses|licenced licensed|grey gray|greys grays|greyer grayer|greyest grayest|greying graying|greyish grayish
harbour harbor|harbours harbors|harbourmaster harbormaster|harbourside harborside|neighbour neighbor|neighbours neighbors|neighbourhood neighborhood|neighbourhoods neighborhoods
neighbourly neighborly|neighbouring neighboring|metre meter|metres meters|kilometre kilometer|kilometres kilometers|centimetre centimeter|centimetres centimeters|millimetre millimeter
millimetres millimeters|litre liter|litres liters|colour color|colours colors|coloured colored|colouring coloring|colourful colorful|colourless colorless|discoloured discolored|mum mom|mums moms|centre center
centres centers|centred centered|centring centering|centrepiece centerpiece|kerb curb|kerbs curbs|kerbside curbside|favourite favorite|favourites favorites|favour favor|favours favors|favoured favored|favourable favorable
practise practice|practised practiced|practises practices|practising practicing|apologise apologize|apologised apologized|apologises apologizes|apologising apologizing
maths math|recognise recognize|recognised recognized|recognises recognizes|recognising recognizing|recognisable recognizable|unrecognisable unrecognizable|cancelled canceled|cancelling canceling
programme program|programmes programs|honour honor|honours honors|honoured honored|honouring honoring|honourable honorable|dishonour dishonor|judgement judgment|judgements judgments
tyre tire|tyres tires|jeweller jeweler|jewellers jewelers|jewellery jewelry|travelling traveling|travelled traveled|traveller traveler|travellers travelers|pyjamas pajamas
defence defense|defences defenses|defenceless defenseless|offence offense|offences offenses|cheque check|cheques checks|sabre saber|sabres sabers|moustache mustache|moustaches mustaches|moustached mustached
labelled labeled|labelling labeling|realise realize|realised realized|realises realizes|realising realizing|organise organize|organised organized|organises organizes|organising organizing|organiser organizer|organisers organizers
organisation organization|organisations organizations|disorganised disorganized|rumour rumor|rumours rumors|rumoured rumored|draught draft|draughts checkers|draughty drafty|theatre theater|theatres theaters|counsellor counselor|counsellors counselors
mould mold|moulds molds|mouldy moldy|moulding molding|mouldings moldings|moulded molded|storey story|storeys floors|tonne ton|tonnes tons|learnt learned|dreamt dreamed|spoilt spoiled|leant leaned|spelt spelled|fulfil fulfill|fulfils fulfills|enrol enroll|enrols enrolls
plough plow|ploughs plows|ploughed plowed|ploughing plowing|analyse analyze|analysed analyzed|analyses analyzes|analysing analyzing|paralysed paralyzed|marvellous marvelous|labour labor|labours labors|laboured labored|labourer laborer|labourers laborers
memorise memorize|memorised memorized|memorises memorizes|memorising memorizing|improvise improvise|criticise criticize|criticised criticized|criticises criticizes|criticising criticizing|specialise specialize|specialised specialized|specialises specializes|specialising specializing|specialisation specialization
cosy cozy|cosier cozier|cosiest coziest|modelled modeled|modelling modeling|modeller modeler|stabilise stabilize|stabilised stabilized|quarrelling quarreling|quarrelled quarreled|doughnut donut|doughnuts donuts|sulphur sulfur|sulphurous sulfurous|behaviour behavior|behaviours behaviors
armour armor|armours armors|armoured armored|armoury armory|armourer armorer|armourers armorers|flavour flavor|flavours flavors|flavoured flavored|humour humor|humoured humored|vapour vapor|vapours vapors|odour odor|odours odors|parlour parlor|parlours parlors|splendour splendor|endeavour endeavor|saviour savior|savour savor|valour valor|vigour vigor|clamour clamor|fervour fervor|candour candor|rigour rigor|tumour tumor|demeanour demeanor
calibre caliber|fibre fiber|fibres fibers|spectre specter|spectres specters|lustre luster|lustreless lusterless|sombre somber|meagre meager|manoeuvre maneuver|manoeuvres maneuvers|sceptical skeptical|sceptic skeptic|sceptics skeptics|signalled signaled|signalling signaling|fuelled fueled|levelled leveled|levelling leveling|woollen woolen|skilful skillful|skilfully skillfully|wilful willful|aluminium aluminum
aeroplane airplane|aeroplanes airplanes|ageing aging|whilst while|amongst among|emphasise emphasize|minimise minimize|maximise maximize|summarise summarize|civilised civilized|crystallised crystallized|materialised materialized|materialises materializes|materialise materialize|neutralise neutralize|neutralised neutralized|normalised normalized|mobilised mobilized|authorised authorized|authorise authorize|unauthorised unauthorized|hypnotised hypnotized|energised energized|equalise equalize
capitalise capitalize|finalised finalized|finalise finalize|prioritise prioritize|socialise socialize|socialising socializing|sympathise sympathize|visualise visualize|vandalised vandalized|terrorised terrorized|victimised victimized|patronising patronizing|agonising agonizing|mesmerised mesmerized|mesmerising mesmerizing|traumatised traumatized|grovelling groveling|shrivelled shriveled|swivelled swiveled|unravelled unraveled|unravelling unraveling|totalled totaled|tunnelling tunneling|channelling channeling|channelled channeled|panelled paneled|duelling dueling|duelled dueled|duellist duelist|duellists duelists|dialled dialed|dialling dialing|chiselled chiseled|gravelled graveled|bejewelled bejeweled|crenellated crenelated
catalogue catalog|catalogues catalogs|catalogued cataloged
"""
MAP = {}
for pair in PAIRS.replace("\n", "|").split("|"):
    pair = pair.strip()
    if pair:
        a, b = pair.split(" ", 1)
        if a != b:
            MAP[a] = b
RX = re.compile(r"(?<![\w.:/#|])(" + "|".join(sorted(MAP, key=len, reverse=True)) + r")(?![\w/|]|:\w|\.\w)", re.I)

# (strings with spaces that are lists of ids, by a piece of them)
LISTS = []
# (single words that a player sees, by the key they stand under)
SHOWN = re.compile(r"\b(text|Text|title|Title|label|name|sub|kicker|head|note|line|say|word|short|desc|role|job|where|place|verb)\s*=\s*$")


def strings(s):
    """(start, end, inside) of every string that stands in the code; comments are stepped over"""
    i, n = 0, len(s)
    while i < n:
        c = s[i]
        if c == "-" and s.startswith("--", i):
            m = re.compile(r"--\[(=*)\[").match(s, i)
            if m:
                e = s.find("]" + m.group(1) + "]", m.end())
                i = n if e < 0 else e + 2 + len(m.group(1))
            else:
                e = s.find("\n", i)
                i = n if e < 0 else e
        elif c in "\"'`":
            j = i + 1
            while j < n and s[j] != c and s[j] != "\n" or (j < n and s[j] == "\n" and c == "`"):
                j += 2 if s[j] == "\\" else 1
            yield i + 1, min(j, n), s[i + 1:j]
            i = j + 1
        elif c == "[":
            m = re.compile(r"\[(=*)\[").match(s, i)
            if m:
                e = s.find("]" + m.group(1) + "]", m.end())
                e = n if e < 0 else e
                yield m.end(), e, s[m.end():e]
                i = e + 2 + len(m.group(1))
            else:
                i += 1
        else:
            i += 1


def like(old, new):
    if old.isupper() and len(old) > 1:
        return new.upper()
    if old[0].isupper():
        return new[0].upper() + new[1:]
    return new


def prose(s, a, t):
    if len(t) > 6000 or t.startswith("^") or "%f[" in t:
        return False
    if " " in t.strip():
        return not any(p in t for p in LISTS)
    if " " in t: # (one word and a space: a piece of a line, or of a key a check makes up: tag .. " licence")
        return not re.search(r"\[[^\]\n]*\.\.\s*$", s[max(0, a - 60):a - 1])
    # (a part of a model has a name too: { name = "Tyre" }) at the end of its line)
    return bool(t[:1].isupper() and SHOWN.search(s[max(0, a - 24):a - 1]) and not s.startswith('" })', a + len(t)))


def files():
    for top in ("src", "tests", "tools"):
        for root, dirs, names in os.walk(top):
            dirs[:] = [d for d in dirs if d != "node_modules" and not d.endswith(("Pack", "Packs"))] # (models: no text)
            for f in sorted(names):
                if f.endswith(".luau"):
                    yield os.path.join(root, f)


def main():
    fix, listing = "--fix" in sys.argv, "--list" in sys.argv
    left, changed = [], 0
    for p in files():
        s = open(p, encoding="utf-8", errors="surrogateescape", newline="").read()
        out, at = [], 0
        for a, b, t in strings(s):
            if not RX.search(t) or not prose(s, a, t):
                continue
            new = RX.sub(lambda m: like(m.group(1), MAP[m.group(1).lower()]), t)
            if new != t:
                left.append((p, s.count("\n", 0, a) + 1, t))
                out.append(s[at:a]); out.append(new); at = b
        if fix and out:
            out.append(s[at:])
            open(p, "w", encoding="utf-8", errors="surrogateescape", newline="").write("".join(out))
            changed += 1
    if listing:
        for p, l, t in left:
            print("%s:%d: %s" % (p, l, t[:200]))
    if fix:
        print("%d texts put right in %d files" % (len(left), changed))
        return 0
    if left and not listing:
        for p, l, t in left[:20]:
            print("  %s:%d: %s" % (p, l, t[:140]))
    print("spelling: %d texts still spelled the British way" % len(left))
    return 1 if left else 0


if __name__ == "__main__":
    sys.exit(main())
