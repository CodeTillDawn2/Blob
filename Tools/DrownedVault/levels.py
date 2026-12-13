"""Replay the design recipes with lighter primitives and the same local origin."""
import runpy
from pathlib import Path

import forms


def lower_levels():
    original = forms.items[:]
    levels = []
    try:
        for level in (1,2):
            forms.lod = level
            forms.items.clear()
            # Inlays, stitches and individual fasteners are close-view geometry.
            runpy.run_path(str(Path(__file__).with_name('vault.py')))
            assert [m.title for m in original]==[m.title for m in forms.items]
            levels.append(forms.items[:])
    finally:
        forms.items[:] = original
        forms.lod = 0
    return levels


def prune(item,span):
    """Drop whole small details on LOD2, never individual triangles or long thin rails."""
    polys,groups = [],[]
    pos = 0
    for a,b in item.groups:
        polys.extend(item.polys[pos:a])
        pos = b
        coords = [p for face,_ in item.polys[a:b] for p in face]
        lengths = [max(d)-min(d) for d in zip(*coords)]
        color = item.polys[a][1]
        cutoff = .035 if color in ('glow','sun','acid','gold','ink','white') else .067
        if item.title in ('Condensation Pearls','Brick Spall'):
            cutoff = .022
        if max(lengths) < span*cutoff:
            continue
        groups.append((len(polys),len(polys)+b-a))
        polys.extend(item.polys[a:b])
    polys.extend(item.polys[pos:])
    item.polys,item.groups = polys,groups


# First-level candidates by encounter. These IDs also drive the offline sewer filter.
SEWER = {
    'Drip Basin': [1,3,4,16,18,20,25,56,62,66,70,76,81,85,92],
    'Sluice and pipe maze': [5,11,12,14,19,22,23,26,27,36,86],
    'Flooded chasm and cistern': [6,7,8,9,10,15,17,24,28,45,64,82,84],
    'Rat warren': [13,21,29,35,38,67,69,72,77,89],
    'Emergence shaft': [30,65,98],
}


def zone(number):
    if number>130:
        return ['Drip Basin','Drip Basin','Sluice and pipe maze','Sluice and pipe maze',
                'Flooded chasm and cistern','Flooded chasm and cistern','Rat warren',
                'Emergence shaft','Beyond the sewer','Beyond the sewer'][(number-131)//2]
    if number>110:
        return ['Drip Basin','Flooded chasm and cistern','Drip Basin','Sluice and pipe maze',
                'Rat warren','Sluice and pipe maze','Drip Basin','Drip Basin','Emergence shaft',
                'Sluice and pipe maze','Drip Basin','Rat warren','Drip Basin','Emergence shaft',
                'Flooded chasm and cistern','Rat warren','Drip Basin','Flooded chasm and cistern',
                'Sluice and pipe maze','Flooded chasm and cistern'][number-111]
    if number>100:
        return 'Drip Basin'
    return next((name for name,ids in SEWER.items() if number in ids),'')
