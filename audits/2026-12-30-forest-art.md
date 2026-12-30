# Forest art pass audit, 2026-12-30

Audit 6 (colour and value separation, `AUDITS.md`) on the forest's nine
views, `dec30-fixes` (before) against `dec30-forest-art` (after). Numbers
only. Nothing here is a recommendation.

Made with the plateau's tools unchanged (`audits/2026-12-29-plateau/tools`:
`color_pass.gd` with its wall rows left out, `colour.py` from the baseline,
`colour_p90.py`), Godot 4.7.2 under Xvfb at 1280x720. Each figure is the
median over that kind's views of dL*, the thing against the ring 8 screen px
round it.

| Thing | Median before | Median after | Brightest tenth before | Brightest tenth after | Views under 5, before / after (median) |
|---|---|---|---|---|---|
| Vine | 8.4 | 9.5 | 36.9 | 47.6 | 3 / 3 |
| Ground surface | 8.7 | 8.7 | 12.9 | 13.0 | 5 / 4 |
| Wood | 12.2 | 11.7 | 23.5 | 23.4 | 3 / 3 |
| Enemy | 2.9 | 2.7 | 47.2 | 47.2 | 5 / 5 |
| Hero | 7.2 | 7.2 | 42.5 | 42.5 | 2 / 4 |
| Brazier | 13.0 | 13.0 | 25.4 | 25.4 | 1 / 1 |
| Portal | 1.3 | 1.3 | 11.6 | 12.3 | 4 / 4 |
| Cracked branch | 20.5 | 20.1 | 31.7 | 31.6 | 0 / 0 |

A wood rect now holds the dark under a limb's tapered tip, which pulls its
median down while its brightest tenth holds. The hero's art did not change;
its two extra views under 5 are views where a new tree stands behind him.
Before and after pictures: `/mnt/project-files/volta-redux/dec30-fixes/`.
