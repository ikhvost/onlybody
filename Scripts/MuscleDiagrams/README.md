# OnlyBody muscle illustrations

Library movement details use one generated anatomical reference with front and back views. Primary groups are gold (`#E8A23A`), secondary groups pale blue (`#8FABB0`) at 60% opacity for less emphasis, and unselected regions stay gray. The secondary text marker and diagram legend use the same subdued color. All assets are bundled, so the diagram works offline.

## Reference and rendering

- Image: `Apps/iOS/Sources/Resources/Assets.xcassets/MuscleAnatomy.imageset/muscle-anatomy.png`.
- Generated with the built-in ImageGen tool on 2026-10-24. No third-party anatomy artwork is included.

<details>
<summary>Original generation prompt</summary>

> Use case: scientific-educational. Generate a production raster asset for the OnlyBody iOS bodyweight workout app: a neutral grayscale superficial-muscle anatomy mannequin, exactly TWO full-body orthographic views side by side in one square PNG, anterior view on the LEFT and posterior view on the RIGHT. Transparent background. Both figures are the SAME gender-neutral adult athletic human mannequin with realistic moderate proportions, not a bodybuilder, smooth featureless face, no hair, no genitals, neutral smooth pelvic covering. Both stand straight symmetrically in relaxed anatomical A pose with arms slightly separated from trunk, palms forward in front view; legs slightly apart. Identical scale, straight front/back orthographic camera, head top near 5% and feet bottom near 95% of canvas. Front figure centered at 27% canvas width, back figure at 73%; each complete silhouette approximately 32% width with clean space between figures. Precise readable anatomical muscle separations and restrained fine fiber lines: pectorals, deltoids, biceps/triceps, forearm muscle groups, rectus abdominis and obliques, quadriceps, trapezius, latissimus dorsi, spinal erectors, gluteals, hamstrings and calf muscles. Correct muscle attachment boundaries, bilateral symmetry and realistic joints. Style: premium clean 3D anatomical atlas illustration, matte graphite muscle surfaces in mid-dark warm gray, softly lit raised forms and fine warm-gray outlines, enough contrast to be legible on near-black #161614 UI. All muscles must remain NEUTRAL GRAY, no colored highlights at all. No shadows outside bodies, no ground plane, no glow, no environment, no props, no text, no labels, no headings, no borders, no legend, no arrows, no UI. Keep each muscle-region silhouette clean so colored app overlays can be aligned to these regions. Fully include heads, fingers and feet with generous margins. Output one crisp square transparent image.

</details>
- PNG: 1254 × 1254, transparent, unchanged from the generated output.
- SHA-256: `1d29d5095cad9500dfd1e652605fc817aab836acd4f492ab2bce5617a9af716b`.
- `MuscleRegionPaths.swift` contains the aligned boundaries in reference-image coordinates. `MuscleAnatomyView` applies color while preserving the reference's muscle texture and shading. Theme owns colors and layout metrics.
- Replacing or regenerating the reference requires checking and realigning every region boundary. A matching square image size alone does not guarantee alignment.

The 14 regions are Chest, Back, Shoulders, Biceps, Triceps, Forearms, Serratus, Core, Quads, Glutes, Hamstrings, Calves, Hip Flexors and Adductors. `AdditionalMuscleRegionPaths.swift` separates the anterior upper-arm biceps, posterior triceps and forearms. Hip Flexors uses a schematic anterior hip projection because some flexors lie deep beneath other muscles.

The OnlyBody and OnlyWeights authoring catalogs store explicit `primaryMuscles`, `secondaryMuscles` and `isFullBody` metadata for every exercise. Regenerate each product’s muscle metadata after editing its catalog, using the commands in [catalog generation](../StoreGenerator/README.md). Generated `ExerciseMuscleCatalog` resolves metadata by exact stable name for both new and existing installs. Persistent legacy fields and exercise IDs remain intact. Unknown legacy exercises retain their saved labels; the historical Arms label expands to Biceps, Triceps and Forearms without guessing a more specific role.

Primary wins over duplicate secondary entries. Unknown regions remain unhighlighted. Full Body remains a filter/category; its exercises have explicit primary and secondary regions. Filters match any primary group. The generator accepts both current groups and saved Arms targets.

See [muscle audit](muscle-audit.md) for variant assumptions and supporting references. These are qualitative programming categories, not measured effort percentages; technique changes the emphasis.

For new exercises using existing regions, update catalog metadata; no new image is needed. Never replace the neutral base with a highlighted image.
