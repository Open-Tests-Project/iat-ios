#!/usr/bin/env python3
"""Writes examples/shapes-pictures.json: an example of a test with pictures.

The ten pictures are plain shapes drawn here, so nobody else has rights in
them. The texts start from the bundled Flowers - Insects test. Needs Pillow.

    python3 scripts/draw-shapes-example.py
"""
import base64
import io
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SIZE, SCALE = 720, 4          # drawn four times as large, then reduced, for smooth edges
INK, PAPER = (38, 70, 83), (255, 255, 255)


def star(points, outer, inner):
    return [(0.5 + (outer if i % 2 == 0 else inner) * math.sin(i * math.pi / points),
             0.5 - (outer if i % 2 == 0 else inner) * math.cos(i * math.pi / points))
            for i in range(2 * points)]


def circle(draw, x, y, r, fill=INK):
    draw.ellipse([x - r, y - r, x + r, y + r], fill=fill)


# Each shape draws on a square of side 1; `draw` is scaled below.
def draw_circle(d): circle(d, 0.5, 0.5, 0.38)
def draw_oval(d): d.ellipse([0.08, 0.26, 0.92, 0.74], fill=INK)
def draw_ring(d): circle(d, 0.5, 0.5, 0.4); circle(d, 0.5, 0.5, 0.2, PAPER)
def draw_cloud(d):
    for x, y, r in [(0.3, 0.58, 0.2), (0.5, 0.42, 0.24), (0.7, 0.58, 0.2), (0.5, 0.62, 0.2)]:
        circle(d, x, y, r)
def draw_pill(d): d.rounded_rectangle([0.3, 0.08, 0.7, 0.92], radius=0.2, fill=INK)
def draw_triangle(d): d.polygon([(0.5, 0.1), (0.92, 0.86), (0.08, 0.86)], fill=INK)
def draw_diamond(d): d.polygon([(0.5, 0.06), (0.84, 0.5), (0.5, 0.94), (0.16, 0.5)], fill=INK)
def draw_star(d): d.polygon(star(5, 0.44, 0.18), fill=INK)
def draw_cross(d): d.rectangle([0.38, 0.1, 0.62, 0.9], fill=INK); d.rectangle([0.1, 0.38, 0.9, 0.62], fill=INK)
def draw_bolt(d):
    d.polygon([(0.58, 0.06), (0.2, 0.56), (0.46, 0.56), (0.38, 0.94), (0.8, 0.42), (0.54, 0.42)], fill=INK)


SHAPES = {
    "round": [("circle", draw_circle, "A circle", "Un cerchio"),
              ("oval", draw_oval, "An oval", "Un ovale"),
              ("ring", draw_ring, "A ring", "Un anello"),
              ("cloud", draw_cloud, "A cloud of circles", "Una nuvola di cerchi"),
              ("pill", draw_pill, "A rounded bar", "Una barra arrotondata")],
    "angular": [("triangle", draw_triangle, "A triangle", "Un triangolo"),
                ("diamond", draw_diamond, "A diamond", "Un rombo"),
                ("star", draw_star, "A star with five points", "Una stella a cinque punte"),
                ("cross", draw_cross, "A cross", "Una croce"),
                ("bolt", draw_bolt, "A lightning bolt", "Una saetta")],
}


class Scaled:
    """An ImageDraw that takes coordinates on a square of side 1."""
    def __init__(self, draw, side): self.draw, self.side = draw, side
    def _p(self, v): return [tuple(c * self.side for c in p) if isinstance(p, tuple) else p * self.side for p in v]
    def ellipse(self, box, fill): self.draw.ellipse(self._p(box), fill=fill)
    def rectangle(self, box, fill): self.draw.rectangle(self._p(box), fill=fill)
    def polygon(self, points, fill): self.draw.polygon(self._p(points), fill=fill)
    def rounded_rectangle(self, box, radius, fill):
        self.draw.rounded_rectangle(self._p(box), radius=radius * self.side, fill=fill)


def png(shape):
    image = Image.new("RGB", (SIZE * SCALE, SIZE * SCALE), PAPER)
    shape(Scaled(ImageDraw.Draw(image), SIZE * SCALE))
    out = io.BytesIO()
    image.resize((SIZE, SIZE), Image.LANCZOS).quantize(16).save(out, "PNG", optimize=True)
    return out.getvalue()


def replace(text, old, new):
    assert old in text, old
    return text.replace(old, new)


def main():
    test = json.loads((ROOT / "IATCore/Sources/IATCore/Definitions/flowers-insects.json").read_text())
    test["formatVersion"] = 2
    test["id"] = "shapes-pictures"
    test["version"] = "1.0.0"
    test["name"] = {"en": "Round – Angular shapes IAT (pictures)", "it": "IAT Forme tonde – Forme spigolose (figure)"}
    test["sources"] = [
        test["sources"][0],
        "The ten shapes were drawn for Open-Tests-Project by scripts/draw-shapes-example.py of the iOS app's repository; nobody else has rights in them.",
        "The contrast follows the preference for curved objects reported by Bar, M., & Neta, M. (2006). Humans prefer curved visual objects. Psychological Science, 17(8), 645-648.",
        test["sources"][2],
    ]
    labels = {"round": {"en": "Round", "it": "Tondo"}, "angular": {"en": "Angular", "it": "Spigoloso"}}
    attributes = [c for c in test["categories"] if c["role"] == "attribute"]
    test["categories"] = [
        {"id": name, "role": "target", "label": labels[name], "stimuli": {"en": [], "it": []},
         "pictures": [shape[0] for shape in shapes]}
        for name, shapes in SHAPES.items()
    ] + attributes
    test["pictures"] = {
        name: {"type": "image/png", "data": base64.b64encode(png(draw)).decode("ascii"),
               "description": {"en": en, "it": it}}
        for shapes in SHAPES.values() for name, draw, en, it in shapes
    }
    test["reference"] = {
        "target": "round", "attribute": "good",
        "note": "A positive D means the reference target was paired more easily with the reference attribute (Round with Good, Angular with Bad): an automatic preference for round shapes.",
    }

    en, it = test["texts"]["en"], test["texts"]["it"]
    en["title"], it["title"] = "Round - Angular shapes IAT", "IAT Forme tonde - Forme spigolose"
    en["about"] = "An example of a test with pictures: round and angular shapes, sorted together with good and bad words."
    it["about"] = "Un esempio di test con figure: forme tonde e forme spigolose, da classificare insieme a parole positive e negative."
    en["instructions"][0] = replace(en["instructions"][0], "Words representing", "Pictures or words representing")
    en["instructions"][2] = replace(en["instructions"][2],
        "if the categories flowers and good appeared on the separate sides above - names of flowers would go in the flowers category, not the good category",
        "if the categories round and good appeared on the separate sides above - round shapes would go in the round category, not the good category")
    it["instructions"][0] = replace(it["instructions"][0], "una serie di parole in successione", "una serie di figure o di parole in successione")
    it["instructions"][2] = replace(it["instructions"][2],
        "se le categorie fiori e positivo appaiono su lati diversi dello schermo, i nomi di fiori andranno nel lato della categoria fiori, non in quello della categoria positivo",
        "se le categorie tondo e positivo appaiono su lati diversi dello schermo, le forme tonde andranno nel lato della categoria tondo, non in quello della categoria positivo")
    # The Italian instructions speak of words throughout; here a participant sorts pictures too.
    worded = [
        ("la parola al centro appartiene", "l'elemento al centro appartiene"),
        ("Le parole al centro appartengono", "Gli elementi al centro appartengono"),
        ("anche parole che appariranno al centro dello schermo sono cambiate",
         "anche gli elementi che appariranno al centro dello schermo sono cambiati"),
        ("le parole che appariranno al centro", "gli elementi che appariranno al centro"),
    ]
    for old, new in worded:
        assert any(old in t for t in it["instructions"]), old
        it["instructions"] = [t.replace(old, new) for t in it["instructions"]]
    assert not any("parola" in t or "parole che" in t for t in it["instructions"])
    en["interpretation"] = [
        replace(replace(t, "Flowers", "round shapes"), "Insects", "angular shapes") for t in en["interpretation"]]
    it["interpretation"] = [
        t.replace("i Fiori rispetto agli Insetti", "le forme tonde rispetto a quelle spigolose")
         .replace("gli Insetti rispetto ai Fiori", "le forme spigolose rispetto a quelle tonde")
         .replace("tra Fiori e Insetti", "tra forme tonde e forme spigolose")
        for t in it["interpretation"]]
    assert not any("Fiori" in t or "Insetti" in t for t in it["interpretation"])

    path = ROOT / "examples/shapes-pictures.json"
    path.write_text(json.dumps(test, ensure_ascii=False, indent=2, sort_keys=True) + "\n")
    sizes = [len(base64.b64decode(p["data"])) for p in test["pictures"].values()]
    print(f"{path.relative_to(ROOT)}: {path.stat().st_size} bytes, pictures of {min(sizes)} to {max(sizes)} bytes")


if __name__ == "__main__":
    main()
