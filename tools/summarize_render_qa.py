"""Create labelled review sheets from actual Godot captures (not source art)."""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1] / 'outputs/overnight-qa/render'
NAMES = {0: 'Big Monster', 2: 'Luchador', 10: 'Nathan Black', 11: 'Kemper'}
MOVES = ['LP', 'MP', 'HP', 'LK', 'MK', 'HK', 'Signature', 'Secondary', 'Taunt']

for character, name in NAMES.items():
    source = Image.open(ROOT / f'fighter_{character}.png').convert('RGBA')
    rows = source.height // 448
    sheet = Image.new('RGB', (768, rows*184), '#253044')
    draw = ImageDraw.Draw(sheet)
    for row in range(rows):
        draw.text((6,row*184+4), f'{name}: {MOVES[row]} (right-facing; left is pixel-checked)', fill='white')
        for frame in range(4):
            cel = source.crop((frame*384+96,row*448+32,frame*384+288,row*448+192))
            sheet.paste(cel,(frame*192,row*184+24),cel)
    sheet.save(ROOT / f'review_{character}.png')

for attacker in (10,11):
    sheet = Image.new('RGB',(768,4*184),'#253044')
    draw = ImageDraw.Draw(sheet)
    for row,victim in enumerate(NAMES):
        source = Image.open(ROOT / f'pair_{attacker}_{victim}.png').convert('RGBA')
        draw.text((6,row*184+4),f'{NAMES[attacker]} on {NAMES[victim]}',fill='white')
        for frame in range(4):
            cel=source.crop((frame*384+96,32,frame*384+288,192))
            sheet.paste(cel,(frame*192,row*184+24),cel)
    sheet.save(ROOT / f'review_pairs_{attacker}.png')
