"""The figure itself: wide box torso, chunky limbs, softly bevelled, no hands."""
from geo import *
from piece import piece


@piece("body_torso", "torso", ao=False)
def _(p):
    b = 0.07
    p.add(loft([Row(1.0, 0.985 - b, 0.485 - b, 0.08), Row(1 - b * 0.35, 0.985 - b * 0.35, 0.485 - b * 0.35, 0.1, kind="e"), Row(1 - b, 0.985, 0.485, 0.12, kind="e"), Row(-0.80, 0.985, 0.485, 0.12)], bottom=False), "main", flat=0.95)
    # (the hips are in the trousers: no skin between a short jacket and a waistband)
    p.add(loft([Row(-0.80, 0.985, 0.485, 0.12), Row(-1 + b, 0.985, 0.485, 0.12), Row(-1, 0.985 - b, 0.485 - b, 0.08, kind="e")], top=False), "under", flat=0.95)


def limb(p):
    b = 0.08
    w = 0.485
    p.add(loft([Row(1.0, w - b, w - b, 0.08), Row(1 - b * 0.35, w - b * 0.35, w - b * 0.35, 0.1, kind="e"), Row(1 - b, w, w, 0.12, kind="e"), Row(-1 + b, w, w, 0.12), Row(-1 + b * 0.35, w - b * 0.35, w - b * 0.35, 0.1, kind="e"), Row(-1, w - b, w - b, 0.08, kind="e")]), "main", flat=0.95)


piece("body_arm", "arm", ao=False)(limb)
piece("body_leg", "leg", ao=False)(limb)
