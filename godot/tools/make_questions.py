"""Builds data/questions.json: short, silly, educational questions in ten difficulty steps.
Rules: a question is at most 44 characters and every answer at most 10, so it reads in a glance.
Wrong answers are often daft on purpose (a giggle keeps attention), but there is always one clear
right answer. Step 1 suits a 6-year-old; step 10 a confident 9-10-year-old.
Kinds: maths, words, world, animal (about the level's animal).
Run:  python3 tools/make_questions.py
"""
import json, os, random, hashlib
R = random.Random(2026)
ROOT = os.path.join(os.path.dirname(__file__), '..')
OUT = os.path.join(ROOT, 'data', 'questions.json')
QMAX, AMAX = 44, 10
bank, seen = [], set()
rejected = []

def add(tier, kind, q, right, wrong, say=None, an=''):
    right = str(right); wrong = list(dict.fromkeys(str(w) for w in wrong if str(w) != right))[:2]
    if len(wrong) < 2 or q in seen: return False
    if len(q) > QMAX or any(len(o) > AMAX for o in [right] + wrong):
        rejected.append(q); return False
    seen.add(q)
    opts = [{'t': right, 'ok': True}] + [{'t': w, 'ok': False} for w in wrong]
    spoken = say or q.replace(' = ?', ' equals what?').replace('×', 'times').replace('÷', 'divided by')
    bank.append({'id': hashlib.md5(q.encode()).hexdigest()[:10], 'tier': tier, 'kind': kind, 'q': q,
                 'say': spoken, 'opts': opts, 'an': an})
    return True

def near(n, lo=0, spread=3):
    c = set()
    while len(c) < 2:
        d = R.choice([-spread, -2, -1, 1, 2, spread])
        if n + d >= lo: c.add(n + d)
    return list(c)

CRIT = ['frogs', 'ducks', 'snails', 'owls', 'crabs', 'bees', 'foxes', 'seals', 'otters', 'puffins', 'worms', 'bats']
SNACK = ['cakes', 'buns', 'grapes', 'cookies', 'carrots', 'acorns', 'berries', 'sweets']

def gen(n, f):
    made = tries = 0
    while made < n and tries < n * 80:
        tries += 1
        if f(): made += 1

# ------------------------------------------------------------------ maths
def maths():
    def t1():
        k = R.randint(0, 3)
        a, b = R.randint(1, 3), R.randint(1, 2)
        if k == 0: return add(1, 'maths', f'{a} + {b} = ?', a + b, near(a + b, 1))
        if k == 1: n = R.randint(1, 9); return add(1, 'maths', f'One more than {n}?', n + 1, [n, n + 2])
        if k == 2: n = R.randint(2, 10); return add(1, 'maths', f'One less than {n}?', n - 1, [n, n + 1])
        c = R.choice(CRIT); a, b = R.randint(2, 3), 2; return add(1, 'maths', f'{a} {c} + {b} {c}. How many?', a + b, near(a + b, 1))
    gen(28, t1)
    def t2():
        k = R.randint(0, 3)
        if k == 0: a, b = R.randint(2, 6), R.randint(1, 4); return add(2, 'maths', f'{a} + {b} = ?', a + b, near(a + b, 1))
        if k == 1: a = R.randint(3, 5); b = R.randint(1, a - 1); return add(2, 'maths', f'{a} - {b} = ?', a - b, near(a - b, 0))
        if k == 2:
            s = R.choice(SNACK); a = R.randint(3, 6); b = R.randint(1, a - 1)
            return add(2, 'maths', f'{a} {s}. A goat eats {b}! Left?', a - b, near(a - b, 0))
        c = R.choice(CRIT); a, b = R.randint(2, 5), R.randint(2, 4)
        return add(2, 'maths', f'{a} {c} dance. {b} join in! Now?', a + b, near(a + b, 1))
    gen(32, t2)
    def t3():
        k = R.randint(0, 3)
        if k == 0: a = R.randint(5, 10); b = R.randint(1, a - 1); return add(3, 'maths', f'{a} - {b} = ?', a - b, near(a - b, 0))
        if k == 1: a = R.randint(11, 19); return add(3, 'maths', f'What comes after {a}?', a + 1, [a - 1, a + 2])
        if k == 2: s = R.choice([2, 4, 6, 8, 10]); return add(3, 'maths', f'{s}, {s + 2}, {s + 4}, ... next?', s + 6, [s + 5, s + 8])
        c = R.choice(CRIT); a = R.randint(6, 10); b = R.randint(2, 5)
        return add(3, 'maths', f'{a} {c} in a bath. {b} jump out!', a - b, near(a - b, 0), f'{a} {c} in a bath. {b} jump out! How many are left?')
    gen(34, t3)
    def t4():
        k = R.randint(0, 3)
        if k == 0: a = R.randint(1, 9); return add(4, 'maths', f'{a} + ? = 10', 10 - a, near(10 - a, 0), f'{a} add what makes 10?')
        if k == 1: a = R.randint(2, 10); return add(4, 'maths', f'Double {a}?', a * 2, near(a * 2, 1, 2), f'What is double {a}?')
        if k == 2: a, b = R.randint(6, 12), R.randint(3, 8); return add(4, 'maths', f'{a} + {b} = ?', a + b, near(a + b, 1))
        s = R.choice(SNACK); a = R.randint(3, 9)
        return add(4, 'maths', f'Arlo has {a} {s}. Double it!', a * 2, near(a * 2, 1), f'Arlo has {a} {s}. Double it! How many now?')
    gen(36, t4)
    def t5():
        k = R.randint(0, 3)
        if k == 0: a = R.randint(11, 20); b = R.randint(2, 9); return add(5, 'maths', f'{a} - {b} = ?', a - b, near(a - b, 0))
        if k == 1:
            n = R.randint(3, 30); r = 'Even' if n % 2 == 0 else 'Odd'
            return add(5, 'maths', f'Is {n} odd or even?', r, ['Odd' if r == 'Even' else 'Even', 'Wobbly'])
        if k == 2: a = R.choice(range(4, 22, 2)); return add(5, 'maths', f'Half of {a}?', a // 2, near(a // 2, 1), f'What is half of {a}?')
        s = R.choice([5, 10, 15, 20]); st = R.choice([5, 10])
        return add(5, 'maths', f'{s}, {s + st}, {s + 2 * st}, ... next?', s + 3 * st, [s + 3 * st + 1, s + 4 * st])
    gen(38, t5)
    def t6():
        k = R.randint(0, 3)
        if k == 0:
            m = R.choice([2, 5, 10]); n = R.randint(2, 10)
            return add(6, 'maths', f'{n} × {m} = ?', n * m, [n * m + m, n * m - m])
        if k == 1: n = R.randint(21, 89); return add(6, 'maths', f'How many tens in {n}?', n // 10, [n // 10 + 1, n // 10 - 1])
        if k == 2: a, b = R.randint(21, 75), R.randint(2, 9); return add(6, 'maths', f'{a} + {b} = ?', a + b, near(a + b, 1, 10))
        n = R.randint(3, 9)
        c, per, thing = R.choice([('ducks', 2, 'wellies'), ('frogs', 4, 'socks'), ('dogs', 4, 'shoes'), ('owls', 2, 'slippers'), ('bees', 6, 'boots')])
        return add(6, 'maths', f'{n} {c} in {thing}. How many {thing}?', n * per, [n * per + per, n * per - 1])
    gen(38, t6)
    def t7():
        k = R.randint(0, 3)
        if k == 0: m = R.choice([3, 4]); n = R.randint(2, 10); return add(7, 'maths', f'{n} × {m} = ?', n * m, [n * m + m, n * m - 1])
        if k == 1: a = R.randint(30, 90); b = R.randint(11, 29); return add(7, 'maths', f'{a} - {b} = ?', a - b, near(a - b, 0, 10))
        if k == 2: a = R.choice([4, 8, 12, 16, 20, 24, 40]); return add(7, 'maths', f'A quarter of {a}?', a // 4, [a // 2, a // 4 + 1], f'What is a quarter of {a}?')
        h = R.randint(1, 10)
        return add(7, 'maths', f"It's {h} o'clock. One hour later?", f"{h + 1} o'clock", [f"{h} o'clock", f"{h + 2} o'clock"])
    gen(40, t7)
    def t8():
        k = R.randint(0, 3)
        if k == 0:
            m = R.randint(6, 9); n = R.randint(3, 9)
            return add(8, 'maths', f'{n} × {m} = ?', n * m, [n * m + m, n * m + 1])
        if k == 1:
            per = R.randint(2, 6); kids = R.randint(2, 5); s = R.choice(SNACK)
            return add(8, 'maths', f'{per * kids} {s}, {kids} bears. Each gets?', per, [per + 1, per * 2], f'{per * kids} {s} shared by {kids} bears. How many each?')
        if k == 2: a, b = R.randint(12, 48), R.randint(12, 48); return add(8, 'maths', f'? + {b} = {a + b}', a, near(a, 1, 10), f'What add {b} makes {a + b}?')
        p = R.randint(15, 60); c = R.choice([5, 10, 20])
        return add(8, 'maths', f'Snack {p}p. You pay {p + c}p. Change?', f'{c}p', [f'{c + 5}p', f'{c + 10}p'])
    gen(40, t8)
    def t9():
        k = R.randint(0, 3)
        if k == 0: m = R.randint(3, 9); n = R.randint(3, 9); return add(9, 'maths', f'{m * n} ÷ {m} = ?', n, [n + 1, n - 1])
        if k == 1: m = R.choice([11, 12]); n = R.randint(2, 9); return add(9, 'maths', f'{n} × {m} = ?', n * m, [n * m + m, n * m - 2])
        if k == 2:
            d = R.choice([3, 4, 5]); a = d * R.randint(2, 9); name = {3: 'A third', 4: 'A quarter', 5: 'A fifth'}[d]
            return add(9, 'maths', f'{name} of {a}?', a // d, [a // d + 2, a // d + 1], f'What is {name.lower()} of {a}?')
        n = R.randint(102, 989); pos = R.choice(['hundreds', 'tens', 'ones'])
        dig = {'hundreds': n // 100, 'tens': (n // 10) % 10, 'ones': n % 10}
        return add(9, 'maths', f'{n}: which digit is the {pos}?', dig[pos], [v for kk, v in dig.items() if kk != pos] + [(dig[pos] + 1) % 10])
    gen(40, t9)
    def t10():
        k = R.randint(0, 3)
        if k == 0:
            a, b, c = R.randint(3, 8), R.randint(2, 6), R.randint(2, 9)
            return add(10, 'maths', f'{a} × {b}, then add {c}?', a * b + c, [a * b, a * b + c + 1], f'{a} times {b}, then add {c}. What do you get?')
        if k == 1:
            p1 = R.choice([25, 35, 45, 55]); p2 = R.choice([15, 20, 30, 40])
            return add(10, 'maths', f'{p1}p + {p2}p. Change from £1?', f'{100 - p1 - p2}p', [f'{p1 + p2}p', f'{110 - p1 - p2}p'], f'{p1}p and {p2}p. How much change from one pound?')
        if k == 2: a = R.randint(110, 400); b = R.randint(25, 99); return add(10, 'maths', f'{a} - {b} = ?', a - b, [a - b + 10, a - b - 10])
        w, h = R.randint(2, 9), R.randint(2, 9)
        if R.random() < 0.5: return add(10, 'maths', f'A {w}m by {h}m pen. Area?', f'{w * h} sq m', [f'{2 * (w + h)} sq m', f'{w + h} sq m'], f'A pen is {w} metres by {h} metres. What is its area in square metres?')
        return add(10, 'maths', f'A {w}m by {h}m pen. Fence length?', f'{2 * (w + h)} m', [f'{w * h} m', f'{w + h} m'], f'A pen is {w} metres by {h} metres. How long is the fence all the way round?')
    gen(40, t10)

# ------------------------------------------------------------------ words: (tier, question, right, wrong1, wrong2, [spoken])
def _start(w):
    o = [c for c in 'bmstpg' if c != w[0]]; return (1, f'"{w}" starts with...?', w[0], o[0], o[1], f'Which sound does {w} start with?')
def _end(w):
    o = [c for c in 'bdgkmnpst' if c != w[-1]]; return (2, f'"{w}" ends with...?', w[-1], o[0], o[1], f'Which sound does {w} end with?')
def _after(l):
    return (2, f'Which letter comes after "{l}"?', chr(ord(l) + 1), chr(ord(l) - 1), chr(ord(l) + 2), f'Which letter comes after {l}?')

WORDS = [_start(w) for w in ['cat', 'dog', 'sun', 'pig', 'hen', 'bug', 'fox', 'map', 'net', 'log', 'bat', 'cup', 'duck', 'moon', 'nest', 'frog', 'leaf', 'rock', 'jam', 'van']] + \
        [_end(w) for w in ['cat', 'dog', 'sun', 'pig', 'hen', 'bug', 'map', 'net', 'cup', 'web', 'jam', 'bed', 'hat', 'pot']] + \
        [_after(l) for l in 'bcdfghkmpst'] + [
    (3, 'What rhymes with "cat"?', 'hat', 'dog', 'spaghetti'), (3, 'What rhymes with "frog"?', 'log', 'fish', 'banana'),
    (3, 'What rhymes with "bee"?', 'tree', 'bug', 'pyjamas'), (3, 'What rhymes with "fox"?', 'socks', 'hen', 'jelly'),
    (3, 'What rhymes with "moon"?', 'spoon', 'star', 'wellies'), (3, 'What rhymes with "duck"?', 'truck', 'pond', 'custard'),
    (3, 'What rhymes with "goat"?', 'boat', 'hill', 'noodle'), (3, 'What rhymes with "snake"?', 'cake', 'skin', 'toaster'),
    (3, 'What rhymes with "mouse"?', 'house', 'cheese', 'trumpet'), (4, 'What rhymes with "seal"?', 'wheel', 'fish', 'sock'),
    (4, 'What rhymes with "snail"?', 'tail', 'shell', 'pizza'), (4, 'What rhymes with "bear"?', 'chair', 'cave', 'potato'),
    (4, 'What rhymes with "owl"?', 'towel', 'nest', 'carrot'), (4, 'What rhymes with "whale"?', 'snail', 'sea', 'biscuit'),
    (3, 'Opposite of "hot"?', 'cold', 'warm', 'sausage'), (3, 'Opposite of "big"?', 'small', 'tall', 'wobbly'),
    (3, 'Opposite of "up"?', 'down', 'top', 'jelly'), (3, 'Opposite of "day"?', 'night', 'sun', 'Tuesday'),
    (3, 'Opposite of "fast"?', 'slow', 'quick', 'bouncy'), (3, 'Opposite of "happy"?', 'sad', 'glad', 'pickle'),
    (4, 'Opposite of "wet"?', 'dry', 'damp', 'soggy'), (4, 'Opposite of "loud"?', 'quiet', 'noisy', 'stinky'),
    (4, 'Opposite of "full"?', 'empty', 'heavy', 'burpy'), (4, 'Opposite of "old"?', 'new', 'big', 'fluffy'),
    (4, 'Opposite of "push"?', 'pull', 'lift', 'sneeze'), (4, 'Opposite of "early"?', 'late', 'soon', 'muddy'),
    (4, 'Which word has "sh"?', 'shell', 'seal', 'chick'), (4, 'Which word has "ch"?', 'chick', 'shell', 'thumb'),
    (4, 'Which word has "th"?', 'three', 'tree', 'free'), (4, 'Which word has "ee"?', 'bee', 'bed', 'bat'),
    (4, 'Which word has "oo"?', 'moon', 'man', 'mitten'), (4, 'Which word has "ai"?', 'rain', 'run', 'ran'),
    (5, 'Which word has "ar"?', 'star', 'stir', 'step'), (5, 'Which word has "or"?', 'horse', 'house', 'hose'),
    (5, 'One mouse, two...?', 'mice', 'mouses', 'meeses'), (5, 'One sheep, two...?', 'sheep', 'sheeps', 'shoop'),
    (5, 'One goose, two...?', 'geese', 'gooses', 'goosies'), (5, 'One fox, two...?', 'foxes', 'foxs', 'foxies'),
    (5, 'One tooth, two...?', 'teeth', 'tooths', 'toothies'), (5, 'One foot, two...?', 'feet', 'foots', 'footsies'),
    (6, 'One wolf, two...?', 'wolves', 'wolfs', 'woofs'), (6, 'One leaf, two...?', 'leaves', 'leafs', 'leafies'),
    (6, 'One child, two...?', 'children', 'childs', 'kidlets'), (6, 'One baby, two...?', 'babies', 'babys', 'babyz'),
    (5, 'rain + bow = ?', 'rainbow', 'bowrain', 'rainy'), (5, 'star + fish = ?', 'starfish', 'fishstar', 'stars'),
    (5, 'butter + fly = ?', 'butterfly', 'flybutter', 'buttery'), (5, 'hedge + hog = ?', 'hedgehog', 'hoghedge', 'hedges'),
    (5, 'snow + man = ?', 'snowman', 'mansnow', 'snowy'), (5, 'jelly + fish = ?', 'jellyfish', 'fishjelly', 'jellies'),
    (5, 'lady + bird = ?', 'ladybird', 'birdlady', 'ladies'), (5, 'sun + flower = ?', 'sunflower', 'flowersun', 'sunny'),
    (6, 'Spell it right: rabbit', 'rabbit', 'rabit', 'rabbet'), (6, 'Spell it right: friend', 'friend', 'freind', 'frend'),
    (6, 'Spell it right: animal', 'animal', 'animul', 'anymal'), (6, 'Spell it right: turtle', 'turtle', 'turtel', 'tertle'),
    (7, 'Spell it right: because', 'because', 'becos', 'becuase'), (7, 'Spell it right: penguin', 'penguin', 'pengwin', 'pinguin'),
    (7, 'Spell it right: giraffe', 'giraffe', 'jiraffe', 'girafe'), (7, 'Spell it right: dolphin', 'dolphin', 'dolfin', 'dolphen'),
    (7, 'Spell it right: squirrel', 'squirrel', 'squirel', 'skwirrel'), (7, 'Spell it right: elephant', 'elephant', 'elefant', 'eliphant'),
    (8, 'Spell it right: island', 'island', 'iland', 'eyeland'), (8, 'Spell it right: kangaroo', 'kangaroo', 'kangeroo', 'cangaroo'),
    (6, 'Another word for "big"?', 'huge', 'tiny', 'soggy'), (6, 'Another word for "small"?', 'tiny', 'giant', 'loud'),
    (6, 'Another word for "fast"?', 'quick', 'slow', 'sleepy'), (6, 'Another word for "scared"?', 'afraid', 'brave', 'sticky'),
    (6, 'Another word for "shout"?', 'yell', 'whisper', 'hiccup'), (6, 'Another word for "jump"?', 'leap', 'sit', 'snore'),
    (7, 'Another word for "tired"?', 'sleepy', 'awake', 'bouncy'), (7, 'Another word for "begin"?', 'start', 'stop', 'giggle'),
    (7, 'Today I run. Yesterday I...?', 'ran', 'runned', 'runnied'), (7, 'Today I swim. Yesterday I...?', 'swam', 'swimmed', 'swammy'),
    (7, 'Today I fly. Yesterday I...?', 'flew', 'flied', 'flewed'), (7, 'Today I eat. Yesterday I...?', 'ate', 'eated', 'ated'),
    (7, 'Today I go. Yesterday I...?', 'went', 'goed', 'wented'), (7, 'Today I dig. Yesterday I...?', 'dug', 'digged', 'diggled'),
    (8, 'Today I catch. Yesterday I...?', 'caught', 'catched', 'caughted'), (8, 'Today I sleep. Yesterday I...?', 'slept', 'sleeped', 'sleepted'),
    (8, 'Today I find. Yesterday I...?', 'found', 'finded', 'founded'), (8, 'Today I sing. Yesterday I...?', 'sang', 'singded', 'sanged'),
    (8, 'Clap "rabbit". How many beats?', '2', '1', '3'), (8, 'Clap "elephant". How many beats?', '3', '2', '4'),
    (8, 'Clap "fox". How many beats?', '1', '2', '3'), (8, 'Clap "butterfly". How many beats?', '3', '2', '4'),
    (9, 'Clap "caterpillar". How many beats?', '4', '3', '5'), (9, 'Clap "hippo". How many beats?', '2', '3', '1'),
    (8, 'Which is a doing word?', 'swim', 'blue', 'rock'), (8, 'Which is a naming word?', 'tree', 'jump', 'quickly'),
    (9, 'Which is a describing word?', 'fluffy', 'run', 'owl'), (9, 'Which tells you how?', 'slowly', 'snail', 'slow'),
    (8, 'Which needs a capital letter?', 'wales', 'dog', 'tree'), (9, 'Which word joins ideas?', 'because', 'blue', 'sock'),
    (9, '"Not happy" is...?', 'unhappy', 'dishappy', 'grumpface'), (9, '"Not kind" is...?', 'unkind', 'diskind', 'meanie'),
    (9, '"Not tidy" is...?', 'untidy', 'distidy', 'messyish'), (9, '"Not safe" is...?', 'unsafe', 'dissafe', 'eek'),
    (9, '"Not agree" is...?', 'disagree', 'unagree', 'nope'), (9, '"Not like" is...?', 'dislike', 'unlike', 'yuck'),
    (10, 'I can ... the sea.', 'see', 'sea', 'sie', 'I can blank the sea. Which word?'),
    (10, 'There are ... ducks.', 'two', 'to', 'too', 'There are blank ducks. Which word?'),
    (10, 'A ... of cows walked by.', 'herd', 'heard', 'hurd', 'A blank of cows walked by. Which word?'),
    (10, 'The wind ... hard.', 'blew', 'blue', 'bloo', 'The wind blank hard. Which word?'),
    (10, 'A dog wags its ...', 'tail', 'tale', 'tayl', 'A dog wags its blank. Which word?'),
    (10, 'I ... the answer!', 'know', 'no', 'now', 'I blank the answer! Which word?'),
    (10, 'I ate a ... of cake.', 'piece', 'peace', 'peece', 'I ate a blank of cake. Which word?'),
    (10, 'Plural of "cactus"?', 'cacti', 'cactuses', 'ouchies'), (10, 'Opposite of "ancient"?', 'modern', 'old', 'dusty'),
    (10, 'Another word for "enormous"?', 'gigantic', 'minute', 'narrow'), (10, 'Clap "rhinoceros". How many beats?', '4', '3', '5'),
]

def words():
    for w in WORDS:
        t, q, a, w1, w2 = w[:5]
        add(t, 'words', q, a, [w1, w2], w[5] if len(w) > 5 else None)
    names = ['ant', 'bear', 'cat', 'deer', 'eel', 'fox', 'goat', 'hare', 'jay', 'kiwi', 'lion', 'mole', 'newt', 'owl', 'pig', 'rat', 'seal', 'toad', 'vole', 'wren', 'yak', 'zebra']
    for i in range(16):
        ws = R.sample(names, 3); first = min(ws)
        add(7 if i < 8 else 8, 'words', f'ABC order: {", ".join(ws)}. First?', first, [w for w in ws if w != first],
            f'Which comes first in ABC order? {", ".join(ws)}.')

# ------------------------------------------------------------------ world
WORLD = [
    (1, 'Which animal says "moo"?', 'Cow', 'Sheep', 'Teapot'), (1, 'Which animal says "baa"?', 'Sheep', 'Pig', 'Banana'),
    (1, 'Which one can fly?', 'Bird', 'Fish', 'Sofa'), (1, 'Who lives in the sea?', 'Fish', 'Cow', 'Grandad'),
    (1, 'What do we see at night?', 'The moon', 'A rainbow', 'Breakfast'), (1, 'What falls from clouds?', 'Rain', 'Socks', 'Pizza'),
    (1, 'A baby cat is a...?', 'Kitten', 'Puppy', 'Muffin'), (1, 'A baby dog is a...?', 'Puppy', 'Kitten', 'Noodle'),
    (1, 'A baby sheep is a...?', 'Lamb', 'Foal', 'Lump'), (1, 'What colour is grass?', 'Green', 'Blue', 'Spotty'),
    (1, 'What do cows give us?', 'Milk', 'Lemonade', 'Socks'), (1, 'Which is hottest?', 'The sun', 'Snow', 'Ice lolly'),
    (2, 'A baby horse is a...?', 'Foal', 'Lamb', 'Pony-pop'), (2, 'A baby cow is a...?', 'Calf', 'Cub', 'Moolet'),
    (2, 'A baby frog is a...?', 'Tadpole', 'Duckling', 'Hoppit'), (2, 'A baby duck is a...?', 'Duckling', 'Chick', 'Quacky'),
    (2, 'A baby kangaroo is a...?', 'Joey', 'Cub', 'Bouncer'), (2, 'A baby goat is a...?', 'Kid', 'Calf', 'Goatlet'),
    (2, 'Who has a trunk?', 'Elephant', 'Giraffe', 'A car'), (2, 'Who has a super long neck?', 'Giraffe', 'Hippo', 'Worm'),
    (2, 'What do plants need?', 'Water', 'Sweets', 'Telly'), (2, 'Where does a bird live?', 'Nest', 'Burrow', 'Fridge'),
    (2, 'What do bees make?', 'Honey', 'Jam', 'Socks'), (2, 'What do we smell with?', 'Nose', 'Ears', 'Elbows'),
    (3, 'How many legs on a spider?', '8', '6', '100'), (3, 'How many legs on an insect?', '6', '8', '2'),
    (3, 'What comes after winter?', 'Spring', 'Summer', 'Pudding'), (3, 'When do leaves fall?', 'Autumn', 'Spring', 'Bedtime'),
    (3, 'A caterpillar becomes a...?', 'Butterfly', 'Bee', 'Sausage'), (3, 'Frozen water is...?', 'Ice', 'Steam', 'Custard'),
    (3, 'Who has black and white stripes?', 'Zebra', 'Tiger', 'Teacher'), (3, 'How many days in a week?', '7', '5', '99'),
    (3, 'What comes after Monday?', 'Tuesday', 'Sunday', 'Funday'), (3, 'Birds are covered in...?', 'Feathers', 'Fur', 'Glitter'),
    (3, 'Where does a fox live?', 'Den', 'Nest', 'Castle'), (3, 'Where do bees live?', 'Hive', 'Den', 'Bus stop'),
    (4, 'Which eats only plants?', 'Rabbit', 'Lion', 'Shark'), (4, 'Which eats meat?', 'Lion', 'Cow', 'Rabbit'),
    (4, 'How many months in a year?', '12', '10', '365'), (4, 'What comes after March?', 'April', 'May', 'Marchy'),
    (4, 'Fish are covered in...?', 'Scales', 'Feathers', 'Jumpers'), (4, 'Who sleeps all winter?', 'Hedgehog', 'Robin', 'Santa'),
    (4, 'Biggest animal ever?', 'Blue whale', 'Elephant', 'Hamster'), (4, 'Which bird can\'t fly?', 'Penguin', 'Robin', 'Owl'),
    (4, 'Tadpoles grow into...?', 'Frogs', 'Fish', 'Teapots'), (4, 'Capital city of Wales?', 'Cardiff', 'London', 'Narnia'),
    (4, 'Plants need light from...?', 'The sun', 'The moon', 'A torch'), (4, 'What do we hear with?', 'Ears', 'Toes', 'Nose'),
    (5, 'Who is awake at night?', 'Owl', 'Robin', 'Butterfly'), (5, 'A group of fish is a...?', 'School', 'Pride', 'Party'),
    (5, 'A group of birds is a...?', 'Flock', 'Herd', 'Band'), (5, 'A group of wolves is a...?', 'Pack', 'School', 'Choir'),
    (5, 'Which part drinks water?', 'Roots', 'Petals', 'Wheels'), (5, 'What\'s on the Welsh flag?', 'Dragon', 'Lion', 'Penguin'),
    (5, 'Which is a mammal?', 'Dolphin', 'Shark', 'Goldfish'), (5, 'Very hot water turns to...?', 'Steam', 'Ice', 'Jelly'),
    (5, 'Which planet do we live on?', 'Earth', 'Mars', 'Pluto'), (5, 'Which is see-through?', 'Glass', 'Wood', 'Brick'),
    (5, 'What do caterpillars eat?', 'Leaves', 'Rocks', 'Chips'), (5, 'What keeps a bear warm?', 'Fur', 'Scales', 'A scarf'),
    (6, 'The sun is a...?', 'Star', 'Planet', 'Lamp'), (6, 'Which is an amphibian?', 'Frog', 'Snake', 'Duck'),
    (6, 'Which is a reptile?', 'Tortoise', 'Frog', 'Otter'), (6, 'A magnet pulls a...?', 'Paperclip', 'Banana', 'Rubber'),
    (6, 'Kangaroos live in...?', 'Australia', 'Africa', 'Iceland'), (6, 'Lions live in...?', 'Africa', 'Wales', 'Antarctica'),
    (6, 'Polar bears live in...?', 'The Arctic', 'The desert', 'Bath'), (6, 'How many hours in a day?', '24', '12', '100'),
    (6, 'Skin helps us...?', 'Touch', 'Taste', 'See'), (6, 'Which melts in the sun?', 'Ice cream', 'A rock', 'A spoon'),
    (6, 'Birds flying south is...?', 'Migration', 'Snoring', 'Hiccups'), (6, 'Where do plants make food?', 'Leaves', 'Roots', 'Kitchen'),
    (7, 'Hiding by blending in is...?', 'Camouflage', 'Sneezing', 'Juggling'), (7, 'Closest star to Earth?', 'The Sun', 'The Moon', 'Mars'),
    (7, 'Which mammal can fly?', 'Bat', 'Owl', 'Pig'), (7, 'Penguins mostly live in...?', 'Antarctica', 'The Arctic', 'Wales'),
    (7, 'What pumps your blood?', 'Heart', 'Lungs', 'Belly'), (7, 'What pulls things down?', 'Gravity', 'Magnets', 'Gnomes'),
    (7, 'Highest mountain in Wales?', 'Yr Wyddfa', 'Pen y Fan', 'Everest'), (7, 'Longest river in the world?', 'Nile', 'Thames', 'Bathtub'),
    (7, 'A puddle dries up. It...?', 'Evaporates', 'Freezes', 'Giggles'), (7, 'Which teeth bite?', 'Front', 'Back', 'Wobbly'),
    (7, 'What do we breathe in?', 'Oxygen', 'Smoke', 'Soup'), (7, 'Which is a tree?', 'Oak', 'Daisy', 'Carrot'),
    (8, 'Biggest planet?', 'Jupiter', 'Earth', 'Mars'), (8, 'Planets round our Sun?', '8', '5', '100'),
    (8, 'An animal that hunts is a...?', 'Predator', 'Prey', 'Plant'), (8, 'Which has no backbone?', 'Worm', 'Dog', 'Frog'),
    (8, 'Which bone guards your brain?', 'Skull', 'Ribs', 'Toe'), (8, 'Which part makes seeds?', 'Flower', 'Root', 'Stem'),
    (8, 'Earth goes round the Sun in...?', 'A year', 'A day', 'A week'), (8, 'A crab\'s hard coat is a...?', 'Shell', 'Jacket', 'Fur'),
    (8, 'Seeds need water and...?', 'Warmth', 'Ice', 'Salt'), (8, 'Rain and snow fall from...?', 'Clouds', 'Trees', 'Space'),
    (8, 'Which is a mammal?', 'Bat', 'Bee', 'Crab'), (8, 'What do owls cough up?', 'Pellets', 'Feathers', 'Glitter'),
    (9, 'Bees carry what to flowers?', 'Pollen', 'Sand', 'Honey'), (9, 'We get day and night as Earth...?', 'Spins', 'Shrinks', 'Sneezes'),
    (9, 'Eats plants AND meat?', 'Omnivore', 'Herbivore', 'Carnivore'), (9, 'Which keeps heat in best?', 'Wool', 'Metal', 'Glass'),
    (9, 'Where does a river end?', 'The sea', 'A hilltop', 'A teacup'), (9, 'What helps you breathe?', 'Lungs', 'Heart', 'Knees'),
    (9, 'Earth\'s shape is a...?', 'Sphere', 'Cube', 'Pancake'), (9, 'The Moon goes round...?', 'Earth', 'The Sun', 'Mars'),
    (9, 'Plants take in which gas?', 'CO2', 'Oxygen', 'Helium'), (9, 'Wales\'s own language?', 'Welsh', 'French', 'Klingon'),
    (9, 'At risk of dying out?', 'Endangered', 'Dangerous', 'Sleepy'), (9, 'Fish breathe with...?', 'Gills', 'Fins', 'Snorkels'),
    (10, 'Hottest planet?', 'Venus', 'Mercury', 'Mars'), (10, 'Water boils at...?', '100°C', '50°C', '0°C'),
    (10, 'Water freezes at...?', '0°C', '100°C', '20°C'), (10, 'Biggest ocean?', 'Pacific', 'Atlantic', 'Arctic'),
    (10, 'Which energy never runs out?', 'Wind', 'Coal', 'Oil'), (10, 'None left alive means...?', 'Extinct', 'Asleep', 'Hiding'),
    (10, 'A planet\'s path is its...?', 'Orbit', 'Comet', 'Tunnel'), (10, 'An animal\'s home is its...?', 'Habitat', 'Hobby', 'Habit'),
    (10, 'Lightning or thunder first?', 'Lightning', 'Thunder', 'Same time'), (10, 'Fossils are found in...?', 'Rock', 'Clouds', 'Jelly'),
    (10, 'Plants make food from...?', 'Sunlight', 'Moonlight', 'Pizza'), (10, 'Which is a liquid?', 'Water', 'Ice', 'Steam'),
]
def world():
    for t, q, a, w1, w2 in WORLD: add(t, 'world', q, a, [w1, w2])

# ------------------------------------------------------------------ the level's animal: short and silly, three each
ANIMAL_Q = {
    'gorilla': [('Gorillas sleep in a...?', 'Leaf nest', 'Hammock', 'Bathtub'), ('Gorillas love to eat...?', 'Fruit', 'Fish', 'Crisps'), ('A baby gorilla is an...?', 'Infant', 'Owlet', 'Egg')],
    'polarbear': [('Polar bear skin is...?', 'Black', 'Pink', 'Stripy'), ('Polar bears eat...?', 'Seals', 'Grass', 'Toast'), ('Polar bears live in the...?', 'Arctic', 'Desert', 'Jungle')],
    'turtle': [('Turtle eggs hatch on a...?', 'Beach', 'Mountain', 'Bus'), ('Sea turtles love to eat...?', 'Jellyfish', 'Carrots', 'Cheese'), ('Baby turtles race to the...?', 'Sea', 'Shops', 'Moon')],
    'lion': [('A lion family is a...?', 'Pride', 'School', 'Band'), ('Lion cubs are born with...?', 'Spots', 'Hats', 'Stripes'), ('A baby lion is a...?', 'Cub', 'Kit', 'Foal')],
    'capybara': [('Capybaras are great at...?', 'Swimming', 'Flying', 'Skating'), ('Capybaras eat...?', 'Grass', 'Fish', 'Pizza'), ('Biggest rodent ever?', 'Capybara', 'Mouse', 'Hamster')],
    'flamingo': [('Flamingos are pink from...?', 'Shrimp', 'Paint', 'Sunburn'), ('Flamingo chicks are...?', 'Grey', 'Pink', 'Purple'), ('Flamingos often stand on...?', 'One leg', 'Their head', 'A chair')],
    'hedgehog': [('A scared hedgehog...?', 'Rolls up', 'Sings', 'Runs fast'), ('A baby hedgehog is a...?', 'Hoglet', 'Piglet', 'Spikelet'), ('Hedgehogs love to eat...?', 'Beetles', 'Bread', 'Milk')],
    'duck': [('Ducklings can swim...?', 'Day one', 'Age ten', 'Never'), ('Duck feathers are...?', 'Waterproof', 'Sticky', 'Pink'), ('A baby duck is a...?', 'Duckling', 'Gosling', 'Quacklet')],
    'snowleopard': [('Its fluffy tail is like a...?', 'Scarf', 'Spoon', 'Broom'), ('Snow leopards live on...?', 'Mountains', 'Beaches', 'Boats'), ('A baby snow leopard is a...?', 'Cub', 'Calf', 'Chick')],
    'camel': [('A camel\'s hump stores...?', 'Fat', 'Water', 'Sandwiches'), ('Camels live in the...?', 'Desert', 'Sea', 'Arctic'), ('A baby camel is a...?', 'Calf', 'Cub', 'Lump')],
    'fox': [('A fox uses its tail as a...?', 'Blanket', 'Pillow', 'Paintbrush'), ('A baby fox is a...?', 'Cub', 'Kitten', 'Pup-pup'), ('Foxes have a bushy...?', 'Tail', 'Beard', 'Hat')],
    'badger': [('A badger\'s home is a...?', 'Sett', 'Nest', 'Hive'), ('Badgers love to eat...?', 'Worms', 'Cake', 'Fish'), ('Badgers have a stripy...?', 'Face', 'Tail', 'Jumper')],
    'redsquirrel': [('Squirrels bury...?', 'Nuts', 'Bones', 'Socks'), ('Lost nuts grow into...?', 'Trees', 'Rocks', 'Squirrels'), ('A baby squirrel is a...?', 'Kitten', 'Cub', 'Squeak')],
    'dormouse': [('Dormice sleep all...?', 'Winter', 'Summer', 'Lunchtime'), ('Dormice love...?', 'Hazelnuts', 'Fish', 'Peas'), ('A sleepy dormouse curls into a...?', 'Ball', 'Square', 'Pretzel')],
    'barnowl': [('A barn owl\'s face is shaped like a...?', 'Heart', 'Square', 'Banana'), ('Barn owls hunt...?', 'Mice', 'Fish', 'Carrots'), ('A baby owl is an...?', 'Owlet', 'Eaglet', 'Hootling')],
    'otter': [('Otters can close their...?', 'Ears', 'Tails', 'Paws'), ('Otters love to eat...?', 'Fish', 'Grass', 'Jelly'), ('A baby otter is a...?', 'Cub', 'Calf', 'Ottie')],
    'kingfisher': [('Kingfishers dive in to catch...?', 'Fish', 'Leaves', 'Buses'), ('A kingfisher dives in...?', 'Head first', 'Tail first', 'Backwards'), ('Kingfishers live by...?', 'Rivers', 'Deserts', 'Volcanoes')],
    'frog': [('A frog starts life as a...?', 'Tadpole', 'Puppy', 'Pebble'), ('Frogs love to eat...?', 'Flies', 'Pizza', 'Grass'), ('A tiny young frog is a...?', 'Froglet', 'Hoplet', 'Kitten')],
    'ladybird': [('Ladybirds love to eat...?', 'Greenfly', 'Honey', 'Crisps'), ('How many legs on a ladybird?', '6', '8', '2'), ('Gardeners think ladybirds are...?', 'Helpful', 'Scary', 'Noisy')],
    'bumblebee': [('Bees carry pollen to...?', 'Flowers', 'Rocks', 'Ponds'), ('Bumblebees drink...?', 'Nectar', 'Milk', 'Juice'), ('Bees help flowers make...?', 'Seeds', 'Noise', 'Rain')],
    'puffin': [('A baby puffin is a...?', 'Puffling', 'Puffball', 'Beaky'), ('Puffins carry fish in their...?', 'Beak', 'Pocket', 'Hat'), ('Welsh puffin island?', 'Skomer', 'Jersey', 'Mars')],
    'seal': [('Grey seal pups are born...?', 'White', 'Spotty', 'Bald'), ('Seals love to eat...?', 'Fish', 'Leaves', 'Toast'), ('A baby seal is a...?', 'Pup', 'Cub', 'Foal')],
    'crab': [('A crab\'s skeleton is...?', 'Outside', 'Inside', 'Missing'), ('Crabs walk...?', 'Sideways', 'On walls', 'On hands'), ('Crabs live in...?', 'Rock pools', 'Trees', 'Barns')],
    'starfish': [('Starfish can grow back an...?', 'Arm', 'Ear', 'Eye'), ('How many arms has a starfish?', '5', '2', '20'), ('Starfish live in the...?', 'Sea', 'Sky', 'Woods')],
    'shark': [('Nurse sharks are...?', 'Gentle', 'Grumpy', 'Purple'), ('Nurse sharks hunt at...?', 'Night', 'Lunch', 'School'), ('A baby shark is a...?', 'Pup', 'Cub', 'Doo-doo')],
    'elephant': [('Elephants drink with their...?', 'Trunk', 'Ears', 'Feet'), ('Elephants eat...?', 'Grass', 'Fish', 'Burgers'), ('A baby elephant is a...?', 'Calf', 'Cub', 'Trunklet')],
    'rhino': [('Rhinos roll in mud to stay...?', 'Cool', 'Shiny', 'Hidden'), ('Rhinos eat...?', 'Grass', 'Meat', 'Pasta'), ('A baby rhino is a...?', 'Calf', 'Kid', 'Hornlet')],
    'kangaroo': [('A baby kangaroo is a...?', 'Joey', 'Cub', 'Bouncer'), ('A joey grows in a...?', 'Pouch', 'Nest', 'Box'), ('Kangaroos get about by...?', 'Hopping', 'Flying', 'Skating')],
    'eagle': [('A bald eagle\'s head has...?', 'Feathers', 'No hair', 'A hat'), ('Bald eagles catch...?', 'Fish', 'Buses', 'Kites'), ('A baby eagle is an...?', 'Eaglet', 'Owlet', 'Eggy')],
    'tortoise': [('Giant tortoises can live...?', '100 years', '1 week', '5 days'), ('Tortoises carry a...?', 'Shell', 'Bag', 'Umbrella'), ('Tortoises are...?', 'Slow', 'Speedy', 'Flying')],
}
def animals():
    for an, qs in ANIMAL_Q.items():
        for q, a, w1, w2 in qs: add(0, 'animal', q, a, [w1, w2], None, an)

maths(); words(); world(); animals()
from collections import Counter
c = Counter((q['tier'], q['kind']) for q in bank)
for t in range(0, 11): print(t, {k: c[(t, k)] for k in ('maths', 'words', 'world', 'animal')})
print('total', len(bank), 'rejected as too long', len(rejected))
json.dump(bank, open(OUT, 'w'), ensure_ascii=False, separators=(',', ':'))
