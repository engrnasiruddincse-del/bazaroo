"""Rebuilds assets/emoji/BazarooEmoji.ttf with every emoji used in lib/.

Run after adding a new emoji:  python3 tool/emoji_font.py [NotoColorEmoji.ttf]
Needs fonttools. Noto Color Emoji is under the SIL Open Font License.
"""
import pathlib
import subprocess
import sys

from fontTools.ttLib import TTFont

root = pathlib.Path(__file__).resolve().parent.parent
source = sys.argv[1] if len(sys.argv) > 1 else '/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf'
target = root / 'assets/emoji/BazarooEmoji.ttf'

used = {ord(c) for f in (root / 'lib').rglob('*.dart') for c in f.read_text('utf-8')
        if ord(c) >= 0x1F000 or 0x2190 <= ord(c) <= 0x2BFF or ord(c) in (0xFE0F, 0x200D)}
subprocess.run([sys.executable, '-m', 'fontTools.subset', source,
                '--unicodes=' + ','.join(f'{c:X}' for c in sorted(used)),
                '--layout-features=*', f'--output-file={target}'], check=True)
missing = used - set(TTFont(target).getBestCmap())
print('in font:', len(used - missing), '| left to the phone:', ' '.join(map(chr, sorted(missing))))
