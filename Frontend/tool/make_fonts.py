"""Builds assets/fonts/Inter-*.ttf: static weights of Inter subset to Latin.

usage: python tool/make_fonts.py "Inter[opsz,wght].ttf" assets/fonts
(variable font from github.com/google/fonts, ofl/inter; needs fonttools)
"""
import sys
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer
from fontTools import subset

src, out_dir = sys.argv[1], sys.argv[2]
names = {400: 'Regular', 500: 'Medium', 600: 'SemiBold', 700: 'Bold', 800: 'ExtraBold'}
unicodes = (
    list(range(0x20, 0x7F)) + list(range(0xA0, 0x180))      # Latin, Latin-1, Latin Ext-A
    + list(range(0x2000, 0x2070))                               # spaces, dashes, quotes „“, •, …
    + [0x20AC, 0x2122, 0x2190, 0x2191, 0x2192, 0x2193, 0x2212, 0x2116, 0x2026, 0x00B2, 0x00B3, 0x2713]
)
for weight, name in names.items():
    font = TTFont(src)
    static = instancer.instantiateVariableFont(font, {'wght': weight, 'opsz': 14}, updateFontNames=True)
    opts = subset.Options()
    opts.layout_features = ['kern', 'liga', 'calt', 'ccmp', 'locl', 'mark', 'mkmk', 'tnum', 'case']
    opts.hinting = False
    opts.name_IDs = ['*']
    opts.name_languages = ['*']
    opts.notdef_outline = True
    opts.drop_tables += ['STAT']
    sub = subset.Subsetter(opts)
    sub.populate(unicodes=unicodes)
    sub.subset(static)
    path = f'{out_dir}/Inter-{name}.ttf'
    static.save(path)
    check = TTFont(path)
    cmap = check.getBestCmap()
    missing = [hex(c) for c in (0xE4, 0xF6, 0xFC, 0xDF, 0xC4, 0x20AC, 0x201E, 0x201C, 0xB2) if c not in cmap]
    feats = sorted({fr.FeatureTag for fr in check['GSUB'].table.FeatureList.FeatureRecord}) if 'GSUB' in check else []
    print(path, 'missing:', missing, 'tnum' in feats)
