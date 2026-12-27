"""PROTOTYPE, throwaway: deepens the rough Leos' textures for the game's
light (its wrap light and warm grade wash out a bright palette).

    python art/prototypes/grade_textures.py <textures in> <folder out>"""
import os
import sys

import numpy as np
from PIL import Image

for path in sys.argv[1:-1]:
    a = np.asarray(Image.open(path).convert("RGB")).astype(float) / 255
    head = "Head" in path
    grey = a.mean(2, keepdims=True)
    a = np.clip(grey + (a - grey) * (1.12 if head else 1.3), 0, 1)     # richer
    a = a ** (1.5 if head else 1.15) * (0.82 if head else 0.88)          # deeper, more contrast
    Image.fromarray((a * 255).astype("uint8")).save(os.path.join(sys.argv[-1], os.path.basename(path)), quality=95)
