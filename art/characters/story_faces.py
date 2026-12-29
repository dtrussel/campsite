"""The kids' faces for their story portraits: face_paint.STORY_STATES on
the finished head, baked like the game's face atlas (champion.build), as
`game/tools/story_faces/<kid>_story.webp` + `.tres`. `tools/` stays out of
the exported game: only render_icons.gd reads them, for the portraits
that art/ui/story_art.py cuts round.

Run: .venv-blender/bin/python art/characters/story_faces.py leo|nela
"""

import importlib
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from lib import common  # noqa: E402
from characters import champion, chibi, face_atlas, face_paint, planar  # noqa: E402

FOLDER = "tools/story_faces"


def build(name):
    common.reset(7)
    kid = importlib.import_module("characters." + name)
    head = kid.grown_head()
    crown = max(v.co.z for v in head.data.vertices)
    dense = chibi.lowpoly(head, 6000)
    cells = face_atlas.bake_cells(head, dense, kid.FACE, champion.skin_params(name, crown), face_paint.STORY_STATES, name=name + "_story")
    cells = {state: planar.grade(cell, *champion.SKIN_GRADE) for state, cell in cells.items()}
    os.makedirs(os.path.join(common.ROOT, "game", *FOLDER.split("/")), exist_ok=True)
    title = name.capitalize()
    face_atlas.write_atlas(kid.FACE, cells, name, title + "_Head", title + "_Face_painted", FOLDER, "_story")


if __name__ == "__main__":
    build(sys.argv[1])
