# Lockjaw trial source

The source for the trial is the editable Razor bone-rail hound collectible at Git commit `7dccc6a`. Its Blender file is `art/blender/printables/razor/razor.blend`. The source SHA-256 is `c7901f2b8aa249881503bf9665506b3150c06441f593fc901366854f877ad3e8`.

The Blender export helper at `tools/export_lockjaw_trial.py` uses only the hound's editable parts. It groups them for rigid gait motion, sets the runtime scale and leaves the original Blender file intact.
