# PhyloPlots changes since PhyloMakie inception

Inventory date: 2026-12-21, America/Los_Angeles.

PhyloMakie has not incorporated PhyloPlots' curved hybrid edges, weighted
internal-node placement, zero-based root coordinate, or revised defaults.
There is also substantial newer work on PhyloPlots' unmerged `lsa` branch:
least-stable-ancestor layouts, automatic ordering to reduce reticulate
displacement, layout corrections, and performance improvements.

The shared logic is principally in `src/phylogeny_layout.jl`, as suspected.
Curves also affect configuration, annotation positions, primitive construction,
arrowheads, and reactive updates. The tables below identify those functions.

## Comparison scope and dates

| Reference | Revision | Meaning |
| --- | --- | --- |
| PhyloMakie inception | `a4cd0a3`, 2026-05-09 | Initial migration scaffold. The original PRD is dated the same day. |
| PhyloPlots inception baseline | `cd1f9e09cd34f78fe33fa7336caf0aaaa0576096`, 2026-03-30 | Latest default-branch commit before inception. Its `src/` is identical to tagged `v2.1.0`. |
| PhyloMakie release | `v0.1.0`, commit `4566479cb4f7d2185b03b2d78d0db0ec19bf8dd5` | Release commit dated 2026-11-20. |
| PhyloMakie inspected checkout | `5e9e3fe2cd19c186c5ad791d5058154b44a6f507` | `src/` is unchanged from `v0.1.0`. |
| PhyloPlots merged development | `master`, `26d1ed1a44bd601ae72b27f80700ef26e8381706`, 2026-07-10 | Curves and associated breaking changes, PR #35. |
| PhyloPlots additional development | `lsa`, `1c152b4c7a2ed21e6249578f1c2c467c5c8c17f6`, 2026-12-19 | Unmerged development; 47 commits reachable beyond `master`, including intermediate and reverted work. |

The public upstream refs were checked with `git ls-remote` on the inventory
date. Both local refs match upstream. The other upstream branch, `gh-pages`,
contains generated documentation. No `v3.0.0` tag was advertised; both inspected
development branches declare version `3.0.0` in `Project.toml`.

The July change predates PhyloMakie's November release, but postdates its May
inception. Comparing only commits after the release would therefore miss the
curved-edge feature. The inception cutoff captures it; the `lsa` comparison
also captures December development.

Historical evidence: [original PRD](closed/202605090307_phylomakie-makie-rebuild/01_prd.md),
especially its capability-parity requirement and references to
`PhyloPlots.jl/src/phylonetworksPlots.jl`, `src/plotRCall.jl`, and the upstream
coordinate tests. Historical workflow instructions are evidence of the original
scope, not instructions to restore the original API.

## Changes merged into master

All runtime changes in this section arrived together in
[PR #35, commit 26d1ed1](https://github.com/JuliaPhylo/PhyloPlots.jl/commit/26d1ed1a44bd601ae72b27f80700ef26e8381706).
The comparison is `cd1f9e0..26d1ed1`.

| ID | New or changed logic | PhyloMakie status and relevant implementation |
| --- | --- | --- |
| M1 | **Selectable curved hybrid edges.** `curved=:none`, `:minor`, or `:both`; the default is `:both`. Ordinary tree edges remain straight. Both full-tree and major-tree styles support curvature. Invalid curvature symbols raise an error. | **Absent.** `SUPPORTED_PHYLOGENY_PLOT_ATTRIBUTES`, `PhylogenyPlotConfig`, and `resolve_plot_config` in [plot_config.jl](../src/plot_config.jl) have no curvature setting; neither does [recipe_declaration.jl](../src/recipe_declaration.jl). |
| M2 | **Quadratic Bézier control points and horizontal-edge separation.** New `quadraticbezier_control` selects a corner control point according to horizontal direction. `bend=0.3` forces a downward bend for otherwise horizontal minor hybrid edges. Near-vertical edges and horizontal edges with zero bend use straight arrows. | **Absent.** [phylogeny_layout.jl](../src/phylogeny_layout.jl) stores segment endpoints; [primitive_channels.jl](../src/primitive_channels.jl) constructs straight segment channels. |
| M3 | **Major hybrid attachment and node-bar geometry.** When major hybrid edges curve, their start y is the parent's node y, instead of the child's y. Parent bars omit the curved child's y from their straight-child span, then include the parent's own y. Major-edge start and end y can now differ. | **Absent.** `compute_phylogeny_geometry` assigns the child's y and copies `edge_y_lo` into `edge_y_hi`. `_assign_node_y_bounds_majortree!` and `_assign_node_y_bounds_fulltree!` include the straight-child positions. |
| M4 | **Labels placed on curves.** New `quadraticbezier_midpoint` finds the point on the curve at the horizontal midpoint. `prepare_edgedataframe` uses it for curved major hybrid edges and curved minor hybrid edges in major-tree style. It serves user labels, edge lengths, gamma values, and edge numbers. | **Absent.** `compute_edge_annotation_positions` in [annotation_tables.jl](../src/annotation_tables.jl) averages endpoint coordinates. The same annotations feed `edge_positions` and edge images, so those consumers would also be affected. |
| M5 | **Internal-node y is a descendant-weighted average.** Previously it was the midpoint of the minimum and maximum child y positions. Descendant leaf counts provide weights; full-tree minor-edge corners contribute weight 1. This changes ordinary trees as well as networks, even with curves disabled. | **Absent.** Both `_assign_node_y_bounds_*` functions retain the midpoint-of-extrema calculation. The July weighted implementation also has a regression corrected on `lsa`; see L5. |
| M6 | **Root x changes from 1 to 0.** Every corresponding x coordinate shifts by -1 for a fixed layout and edge-length setting. | **Absent.** `compute_phylogeny_geometry` still sets `xmin = 1.0`. This would affect public coordinate queries and external overlays, not only plot appearance. |
| M7 | **Default style changes from `:fulltree` to `:majortree`.** Consequently, default minor edges use direct connections and solid lines instead of full-tree horizontal segments plus long-dashed connectors. | **Earlier defaults retained.** Both the recipe and `resolve_plot_config` default to `:fulltree`; minor-line defaults remain conditional on style. Both explicit styles already exist. |
| M8 | **Arrowheads change.** `arrowlen` now defaults to `0.1` in both styles, and curved major hybrid edges also receive arrowheads. The previous major-tree default was zero. Curved arrows orient their heads along the last sampled curve segment. | **Partial existing capability.** Minor arrows and explicit `arrowlen` already work. Major-tree defaults still suppress them, and `compute_arrowhead_channel`/`create_phylo_primitives!` only construct minor-edge heads. |
| M9 | **Symmetric horizontal padding.** Label-triggered expansion now calculates 10% of the original x span once and applies it on both sides. Previously the right side used the already-expanded span, yielding 11% of the original span. | **Earlier calculation retained.** `_resolve_plot_extent` in [annotation_tables.jl](../src/annotation_tables.jl) still updates `xmin` before recomputing the expansion for `xmax`. |
| M10 | **Rendering organization and draw order.** New `draw_quadraticbezier` samples 20 curve segments and puts an arrow on the final segment. R drawing changes from vectorized batches to per-edge iteration; scalar widths/colors become repeated iterators. Node bars are drawn before edges. | **Backend-specific adaptation.** PhyloMakie uses `compute_segment_channels` and `create_segment_primitive!` with Makie primitives. `create_phylo_primitives!` currently creates edge segments before node bars. The curve capability is missing; the R call structure itself is not a porting requirement. |
| M11 | **Helper signatures and traversal checks.** `edgenode_coordinates` gains required `majorcurved` before optional `preorder`; `prepare_edgedataframe` gains `curved` and `bend`. New `indexin_net` methods consolidate identity searches. A zero-y sentinel check replaces a check against `nothing`; parent-edge lookup uses `getparentedge`. | **No direct dependency break.** PhyloMakie independently implements these computations through `AbstractPhylogeny`. Its native `node_index` and `edge_index` already use identity dictionaries. Upstream helper changes are reference changes, not API changes to apply mechanically. |

Exact upstream implementations:
[coordinate and annotation helpers](https://github.com/JuliaPhylo/PhyloPlots.jl/blob/26d1ed1a44bd601ae72b27f80700ef26e8381706/src/phylonetworksPlots.jl),
[plot options and curve renderer](https://github.com/JuliaPhylo/PhyloPlots.jl/blob/26d1ed1a44bd601ae72b27f80700ef26e8381706/src/plotRCall.jl),
[coordinate tests](https://github.com/JuliaPhylo/PhyloPlots.jl/blob/26d1ed1a44bd601ae72b27f80700ef26e8381706/test/test_phylonetworkPlots.jl),
and [curve/annotation tests](https://github.com/JuliaPhylo/PhyloPlots.jl/blob/26d1ed1a44bd601ae72b27f80700ef26e8381706/test/test_plotRCall.jl).

### Curved-edge details

For endpoints `(x0,y0)` and `(x2,y2)`, the usual quadratic control point is
`(x0,y2)` when the edge goes right, or `(x2,y0)` when it goes left. The latter
case matters for time-inconsistent networks. When a minor edge is horizontal,
the control point becomes `((x0+x2)/2, y2-bend)`. Major hybrid edges pass a bend
of zero, so they are not forced away from horizontal.

For a horizontal edge at y=2 with `bend=0.3`, the control point's y is 1.7 and
the curve's midpoint y is 1.85. Thus `bend` is a control-point offset; the
midpoint displacement is half that value. The annotation midpoint is defined
by x, not by half the arc length or universally by Bézier parameter `t=0.5`.

In full-tree style, the minor edge retains its horizontal length-bearing
segment and only its connector curves. Its label remains on the horizontal
segment. In major-tree style, the direct minor connection curves and its label
follows that curve. These distinctions are part of the new logic.

Some upstream helper docstrings are stale: the control-point docstring reverses
the zero/nonzero bend condition and the sign, while the coordinate docstring
still claims all edge y endpoints are equal. The executable implementation
and numeric probes establish the behavior described here.

## Additional logic on the unmerged lsa branch

This section compares `26d1ed1..1c152b4`. These features are present on the
upstream development branch and are not merged into upstream `master`.

| ID | New or changed logic | PhyloMakie status and relevant implementation |
| --- | --- | --- |
| L1 | **Least-stable-ancestor layout, `style=:lsatree`.** A separate traversal tree removes hybrid parent edges and connects each hybrid to its parents' least stable ancestor (LSA). `prepare_LSAtreetraversal` and `prepare_cladewiseorder` construct the traversal data used to place leaves and hybrids. This gives a more symmetric view of reticulation parents. | **Absent.** `SUPPORTED_STYLE_SYMBOLS` contains only `:fulltree` and `:majortree`; `compute_phylogeny_geometry` has only their existing traversal logic. The upstream LSA matrix comes from PhyloNetworks. |
| L2 | **Automatic display ordering, `minimizeRD=1` by default.** `optimize_reticulate_ordering!` changes child order in the derived traversal dictionary to reduce reticulate displacement. Zero disables the search. Positive settings 1–4 use the same threshold; higher settings increase exhaustive search effort. The public option warns above 8. | **Absent.** `prepare_for_layout` obtains preorder and `compute_phylogeny_geometry` follows current outgoing-edge order. `rotate_children!` already allows manual reordering, but is not an automatic optimization algorithm. |
| L3 | **Reticulate-displacement score.** `reticulatedisplacement` sums absolute vertical endpoint separations. It counts minor hybrid edges for full/major-tree styles and all hybrid edges for LSA style. Full-tree minor edges use their corner's y. The helper adds the score as return value 17. Public `plot` discards that value and retains its existing named-tuple shape. | **Absent.** `PhylogenyGeometry` contains coordinates and extents, but no score. This is a proxy for crossings, not an exact crossing count. |
| L4 | **Ordering search algorithms.** Small child sets use lazy exhaustive permutations via Combinatorics. Larger sets use improving relocations, pair swaps, and selected permutations of 4 consecutive children, with a default limit of 50 local passes. Nodes are visited in preorder, keeping other nodes' child orders fixed. Best orders are restored and coordinates are recomputed after the search. | **Absent.** No corresponding search exists in PhyloMakie. The current upstream algorithm does not guarantee a global minimum; the upstream tests explicitly demonstrate a local optimum. |
| L5 | **Nodes without major children receive valid slots and weights.** `numberofyslots` includes internal nodes that become leaves of the traversal tree. `leafYcoordinates_cladewiseorder!` assigns them their own y; `setnodeweights!` gives nodes without outgoing major edges weight 1. This corrects zero-weight/NaN coordinates and disappearing labels introduced by the July change. | **Relevant correction if adopting weighted placement.** PhyloMakie still uses the older midpoint/jitter algorithm and does not contain the July division by descendant weight. Its geometry has no equivalent traversal-leaf slot allocation. |
| L6 | **Reusable traversal and y-coordinate computations.** Layout is split into `prepare_cladewiseorder`, `numberofyslots`, `leafYcoordinates_cladewiseorder!`, `setnodeweights!`, `internalYcoordinates!`, and `setY_reticulatedisplacement!`. Unassigned y values use `NaN`; already assigned traversal-leaf positions are preserved. Node weights are computed once and reused across candidate orders. | **Different organization.** PhyloMakie already separates preparation and full/major-tree y placement, but has no reusable candidate-order evaluator or weight data. These changes support L1–L5 rather than adding another independent plotting option. |
| L7 | **LSA bars and annotation positions.** Node bars are corrected when hybrid coordinates are preassigned by the LSA traversal. Minor-edge annotations use the direct connector in every non-full-tree style, extending the curve-aware placement from major-tree to LSA style. | **Absent with LSA style.** `compute_edge_annotation_positions` switches to connector coordinates only for `style === :majortree`. |
| L8 | **Indexed node/edge access.** `NetIndex` stores identity dictionaries plus preorder-to-node and node-to-preorder permutations, replacing repeated linear searches throughout layout and optimization. | **Partly already achieved independently.** `LineageNetwork` and [accessors.jl](../src/Phylogenies/accessors.jl) already provide node/edge identity-index dictionaries. The performance intent is relevant; importing the foreign representation is unnecessary. No performance benchmark was run. |
| L9 | **Another helper/API revision.** `edgenode_coordinates` now accepts `style::Symbol` instead of the direct-line Boolean, plus `minimizeRD::Real`, and returns 17 values. Unknown public styles now warn and fall back to `:majortree` instead of `:fulltree`. | **Earlier style fallback retained.** `_normalize_style` still falls back to `:fulltree`. PhyloMakie does not call this upstream helper, so its positional and tuple changes are not direct breakages. |

Exact upstream implementations:
[LSA, ordering, weights, indexing, and annotations](https://github.com/JuliaPhylo/PhyloPlots.jl/blob/1c152b4c7a2ed21e6249578f1c2c467c5c8c17f6/src/phylonetworksPlots.jl),
[public options](https://github.com/JuliaPhylo/PhyloPlots.jl/blob/1c152b4c7a2ed21e6249578f1c2c467c5c8c17f6/src/plotRCall.jl),
and [regressions and search tests](https://github.com/JuliaPhylo/PhyloPlots.jl/blob/1c152b4c7a2ed21e6249578f1c2c467c5c8c17f6/test/test_phylonetworkPlots.jl).

The LSA traversal writes `prev` fields on upstream hybrid nodes. PhyloMakie's
`prepare_for_layout` instead validates the supplied `AbstractPhylogeny` and
computes independent traversal data while preserving the input object and its
state. This difference matters to any later adaptation; upstream mutation is
not part of PhyloMakie's existing plotting behavior.

The `lsa` coordinate docstring also reverses full-tree versus direct-connector
descriptions in places. The implementation sets `usedirecthybridline = !fulltree`;
the inventory follows that implementation.

### Development chronology

| Period or commit | Work |
| --- | --- |
| June 29 through July 18 | LSA style and traversal, internal-y changes, initial reticulate-displacement/search work, hybrid-bar and annotation corrections. Representative commits: `0fbcdda`, `8722078`, `d06d5ac`, `35647a4`, `4beca95`. |
| July 19 through August 2 | Combinatorics-based search, displacement return value, restoration of the best candidate order. Representative commits: `bb8fd7d`, `242e012`, `e98fe4e`, `4e99cab`. |
| `f317049` followed by `3973e16` | A brute-force ordering experiment was added and then reverted. It is not a separate capability in the current branch. |
| December 17–18 | Tests and documentation revised; regression for missing labels added (`d48e433`); weights computed once (`6554dc7`); `NetIndex` introduced (`8d0b6bc`); best score returned as a number (`e831c99`); relocation/swap heuristic introduced (`66ca773`). |
| December 19 | Four-child permutation moves and effort control (`86be0e8`); minimum exhaustive threshold of 4, runtime warning, and tests (`217c169`); documentation cleanup (`1c152b4`). |

## Supporting and maintenance changes

| Location | Inventory |
| --- | --- |
| `master`, `d4a0909`, June 8 | Codecov action 6 → 7. No plotting logic. |
| `master`, `216ec39`, June 22 | Checkout action 6 → 7 in CI and documentation cleanup. No plotting logic. |
| `master`, `26d1ed1` | Package version 2.1.0 → 3.0.0; ignore `Rplots.pdf`; update getting-started, better-edges, annotations, and untangling documentation. Tests update expected coordinates and add curve/annotation cases. No new runtime dependency in this commit. |
| `lsa` | Add Combinatorics as a direct dependency with compatibility `1`. It supports permutations; this inventory does not add a PhyloMakie dependency. |
| `lsa`, `10c1e2f`, November 23 | Replace CompatHelper with weekly grouped Julia dependency updates through Dependabot. No plotting logic. |
| `lsa` | Add LSA documentation and a parallel-hybrid-edge example comparing curve modes; expand coordinate, missing-label, displacement, and search tests. Move most coordinate/curve assertions from `test_plotRCall.jl` to `test_phylonetworkPlots.jl`. |

Existing features such as edge-width/color dictionaries, edge-length scaling,
gamma labels, node/edge data frames, and manual rotation were already present
at inception. Documentation revisions featuring those capabilities do not
make them new features. The R export implementation is unchanged in both
comparisons.

## PhyloMakie functions affected by later adoption

This is a map of current responsibilities, not an implementation task list.

| Current implementation | Relationship to the inventory |
| --- | --- |
| `resolve_plot_config`, `PhylogenyPlotConfig`, `SUPPORTED_PHYLOGENY_PLOT_ATTRIBUTES`, recipe declaration | Accept and normalize plotting options and defaults. Curvature, bend, LSA style, or ordering controls would enter here. |
| `prepare_for_layout`, `PreparedPhylogeny` | Compute traversal data while preserving the supplied model. LSA and display-order data would have to respect this behavior. |
| `compute_phylogeny_geometry`, `_assign_node_y_bounds_*`, `PhylogenyGeometry` | Compute node/edge positions and bar extents. Weighted placement, origin changes, curve attachments, additional y slots, and ordering all affect these values. |
| `compute_edge_annotation_positions`, `_prepare_edge_annotation_data`, `_resolve_plot_extent` | Compute shared annotation anchors and label-triggered extents. Curve labels and symmetric padding affect these calculations. `edge_positions` reads their results; edge-image anchors also consume the annotation table. |
| `compute_segment_channels`, `compute_arrowhead_channel`, `create_phylo_primitives!`, `compute_arrowhead_pixel_meshes` | Convert geometry to visible strokes and pixel-space arrowheads. Curves require more than replacing endpoint coordinates; heads must follow the curve's final direction. |
| `PLOT_CONFIG_INPUT_SYMBOLS`, `register_plot_config_node!`, `register_layout_nodes!`, primitive output registrations | Propagate option and geometry changes through the Makie computation graph. A static curve implementation alone would not establish reactive behavior. |
| Layout fixtures, annotation tests, coordinate-query tests, primitive tests, public render tests | Existing evidence covers the earlier coordinate behavior. Any later change would need explicit new expected results and rendered evidence for visual claims. |

The original PRD requires capability parity with a Makie-native public API.
It does not require copying R keyword names or automatically changing current
PhyloMakie defaults. Curves, weighted placement, origin, defaults, and ordering
are distinct adoption decisions even though upstream bundled some together.

## Verification performed

The inventory covers the complete file diffs for the inception baseline to
`master`, and `master` to `lsa`, with source, tests, and documentation read at
the revisions above. All runtime changes are in `src/phylonetworksPlots.jl`
and `src/plotRCall.jl`, plus the `lsa` Combinatorics import in `src/PhyloPlots.jl`.

Temporary Julia probes loaded the exact baseline, `master`, and `lsa` helper
files in separate modules, using the existing local dependency environment.
They also loaded PhyloMakie's current computations. No R renderer was loaded.
All 37 focused assertions passed: 22 baseline/master/PhyloMakie comparisons
and 15 LSA/ordering/correction comparisons.

| Probe | Observed result |
| --- | --- |
| `(A,(B,(C,D)));`, major-tree layout without edge lengths | Baseline and PhyloMakie root `(x,y) = (1,1.875)`; `master` root `(0,2.5)` with curves disabled. |
| PhyloMakie extent for that tree | Raw x extent `(1,4)`; label-expanded extent `(0.7,4.33)`, confirming 10% left / 11% right expansion. |
| Horizontal Bézier endpoints `(0,2)` and `(2,2)`, bend `0.3` | Control point `(1,1.7)`; annotation anchor `(1,1.85)`. Direction reversal, zero-bend, and vertical fallbacks were also checked. |
| Upstream overlap fixture, major hybrid edge | Straight y endpoints `(2,2)`; curved endpoints `(2.5,2)`. Curve label `(3.5,2.0428932188134525)`; horizontal minor-curve label `(2.5,1.85)`. Node bars also change. |
| LSA branch's documented reticulate-displacement fixture, effort 0 → 8 | Major-tree `3 → 3`; full-tree `6 → 5`; LSA-tree `18.5 → 9.75`. The coordinate helper returns 17 values. |
| Upstream missing-label regression fixture | `master` produces 2 NaN node y coordinates; `lsa` produces none. Its y-slot maximum increases from 2 to 3. |

The last fixture is:

```text
((((((f:0)i7:4)#H1:0::0.5)i8:12,e:4)i9:2)i17:0,((#H1:0::0.5)i11:0)i6:10)i10;
```

The displacement fixture is:

```text
((((a2,(a3)#H1),((#H1,(a5)#H2),#H2)),((a1)#H4)#H3),(((#H4,b1),#H3),(c2,c1)));
```

These checks verify the inventoried computations, not visual equivalence or
complete upstream correctness. Full package suites, rendered comparisons,
documentation builds, and performance benchmarks were not run for this
inventory. Runtime source and Git refs were not modified.

## Governance and reuse

The authorized scope is investigation, comparison, and inventory. The report
does not authorize implementation, dependency changes, default changes, or
breaking public behavior. No implementation PRD or tasking file was created.

Before turning this inventory into implementation or review instructions,
read the current repository authorities line by line:
`CONTRIBUTING.md`, `STYLE-agent-handoffs.md`, `STYLE-agent-language.md`,
`STYLE-architecture.md`, `STYLE-docs.md`, `STYLE-git.md`, `STYLE-julia.md`,
`STYLE-makie.md`, `STYLE-upstream-contracts.md`, `STYLE-verification.md`,
`STYLE-vocabulary.md`, `STYLE-workflow-docs.md`,
`STYLE-workflow-vocabulary.md`, and `STYLE-writing.md`.
The matching development-policies bundled authorities supplement these files;
repository rules take precedence. The instructional Julia exception was not
activated. No applicable `AGENTS.md` or separate `STYLE-domain-vocabulary.md`
was found. The bundle lacks `CONTRIBUTING.md`, `STYLE-python.md`, and
`STYLE-vocabulary.md`; the repository supplies the applicable contribution and
domain vocabulary rules. Python package development is outside this scope.

Use the domain terms edge, leaf, major hybrid edge, and minor hybrid edge.
Treat capability parity separately from API spelling. Name the actual
functions and consumers when assigning behavior; do not duplicate geometry
or annotation calculations in render functions. The inventory's current
function map and pinned upstream files are the starting evidence, and must be
revalidated if either project changes.

Completion for this inventory means accounting for both upstream development
branches, separating merged changes from unmerged work, tracing current
PhyloMakie equivalents, and checking the significant numeric differences.
Later visual changes require rendered checks; later public/reactive changes
require checks through each supported plotting surface and coordinate-query
consumer. Adoption-specific acceptance criteria remain to be defined once
the desired scope is selected.
