"""
    phylogenyplot(phylogeny; kwargs...) -> Makie.FigureAxisPlot
    phylogenyplot!(axis, phylogeny; kwargs...) -> PhylogenyPlot

Plot any [`AbstractPhylogeny`](@ref) implementing the `Phylogenies` accessor
interface with the PhyloMakie Makie recipe.

Use `plot(phylogeny; kwargs...)` and `plot!(axis, phylogeny; kwargs...)` for the standard
Makie API. `phylogenyplot` and `phylogenyplot!` are package-specific aliases generated
by the recipe. Supported attributes control layout style, edge lengths, leaf
labels, node labels, edge labels, colors, widths, hybrid-edge arrows, and data
limits. Use `nodeimages` and `edgeimages` to attach image annotations without
depending on implementation-assigned node or edge indices.
"""
Makie.@recipe PhylogenyPlot (phylogeny,) begin
    "Inherited Makie clip planes for the rendered primitives."
    clip_planes = @inherit clip_planes Makie.automatic
    "Use phylogeny edge lengths on the x axis."
    useedgelength = false
    "Show leaf labels."
    showleaflabel = true
    "Show internal node names."
    shownodelabel = false
    "Show node numbers."
    shownodenumber = false
    "Show edge lengths."
    showedgelength = false
    "Show edge numbers."
    showedgenumber = false
    "Show hybrid-edge inheritance probabilities."
    showgamma = false
    "Set one edge color or a dictionary keyed by edge number."
    edgecolor = "black"
    "Set the fallback edge color when `edgecolor` is a dictionary."
    defaultedgecolor = nothing
    "Set the color for major hybrid edges."
    majorhybridedgecolor = "deepskyblue4"
    "Set the color for minor hybrid edges."
    minorhybridedgecolor = "deepskyblue"
    "Set one edge width or a dictionary keyed by edge number."
    edgewidth = 1
    "Set the line style for minor hybrid edges, or `\"blank\"` to hide them."
    minorlinetype = nothing
    "Set arrow length for minor hybrid edges and curved major hybrid edges."
    arrowlen = nothing
    "Supply a node label table."
    nodelabel = DataFrame()
    "Supply an edge label table."
    edgelabel = DataFrame()
    "Map node labels, regular expressions, or objects to images."
    nodeimages = nothing
    "Map edge endpoints or objects to images."
    edgeimages = nothing
    # "Scale node label text."
    # nodecex = 1
    "Set the node label font size, following Makie's fontsize convention."
    nodefontsize = @inherit fontsize 16.0f0
    # "Scale edge label text."
    # edgecex = 1
    "Set the edge label font size, following Makie's fontsize convention."
    edgefontsize = @inherit fontsize 16.0f0
    "Set node label color."
    nodelabelcolor = "black"
    "Set edge label color."
    edgelabelcolor = "black"
    "Set edge number color."
    edgenumbercolor = "grey"
    "Set node label alignment."
    nodelabeladj = 1
    "Set edge label alignment."
    edgelabeladj = [0.5, 0]
    "Move leaf labels away from leaf positions."
    leafoffset = 0
    # "Scale leaf label text."
    # leafcex = 1
    "Set the leaf and internal-node label font size, following Makie's fontsize convention."
    leaffontsize = @inherit fontsize 16.0f0
    "Set x data limits."
    xlim = nothing
    "Set y data limits."
    ylim = nothing
    "Choose `:fulltree` or `:majortree` layout style."
    style = :fulltree
    "Curve no hybrid edges (`:none`), minor hybrid edges (`:minor`), or both (`:both`)."
    curved = :none
    "Downward control-point offset, in y data units, for horizontal minor curves."
    bend = 0.3
    "Place internal nodes using `:child_midpoint` or `:descendant_weighted`."
    nodeplacement = :child_midpoint
end

Makie.plottype(::AbstractPhylogeny) = PhylogenyPlot
