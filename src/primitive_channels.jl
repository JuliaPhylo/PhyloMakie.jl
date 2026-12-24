const DEFAULT_NODE_BAR_WIDTH = 1.0f0
const DEFAULT_TEXT_SIZE = 16.0f0
const DEFAULT_ARROW_PIXEL_SCALE = 80.0f0
const DEFAULT_ARROW_WIDTH_RATIO = 0.8f0
const DEFAULT_INVISIBLE_ARROW_SHAFT_WIDTH = 1.0f0
const DEFAULT_ARROW_STROKEWIDTH = 0.75f0

struct SegmentChannel{TLineStyle}
    points::Vector{Makie.Point2f}
    colors::Vector{Makie.RGBAf}
    linewidths::Vector{Float32}
    linestyle::TLineStyle
end

struct PathChannel{TLineStyle}
    points::Vector{Makie.Point2f}
    colors::Vector{Makie.RGBAf}
    linewidths::Vector{Float32}
    linestyle::TLineStyle
end

struct TextChannel{TAlign, TFont}
    positions::Vector{Makie.Point2f}
    strings::Vector{String}
    colors::Vector{Makie.RGBAf}
    fontsizes::Vector{Float32}
    align::TAlign
    font::TFont
end

struct ArrowheadSpecChannel
    colors::Vector{Makie.RGBAf}
    strokecolors::Vector{Makie.RGBAf}
    strokewidth::Float32
    source_indices::Vector{Int}
    startpoints::Vector{Makie.Point2f}
    endpoints::Vector{Makie.Point2f}
    directionpoints::Vector{Makie.Point2f}
    tiplengths::Vector{Float32}
    tipwidths::Vector{Float32}
end

struct PrimitiveChannels{
        TEdgeSegments,
        TNodeBars,
        TMinorShafts,
        TArrowheads,
        TLeafLabels,
        TInternalNames,
        TNodeNumbers,
        TNodeLabels,
        TEdgeLabels,
        TEdgeLengths,
        TMinorGamma,
        TMajorGamma,
        TEdgeNumbers,
    }
    edge_segments::TEdgeSegments
    node_bars::TNodeBars
    minor_edge_shafts::TMinorShafts
    hybrid_arrowheads::TArrowheads
    leaf_labels::TLeafLabels
    internal_node_names::TInternalNames
    node_numbers::TNodeNumbers
    node_labels::TNodeLabels
    edge_labels::TEdgeLabels
    edge_lengths::TEdgeLengths
    minor_gamma_labels::TMinorGamma
    major_gamma_labels::TMajorGamma
    edge_numbers::TEdgeNumbers
    data_limits::Makie.Rect3d
end

function _resolve_color(value)::Makie.RGBAf
    return convert(Makie.RGBAf, Makie.to_color(value))
end

function _transparent_color(color::Makie.RGBAf)::Makie.RGBAf
    return Makie.RGBAf(color.r, color.g, color.b, 0.0f0)
end

function compute_edge_colors(
        prepared_phylogeny::PreparedPhylogeny,
        config::PhylogenyPlotConfig,
    )::NamedTuple{(:edgecolors, :minor_edgecolors, :defaultedgecolor)}
    phylogeny = prepared_phylogeny.phylogeny
    edgecolor_mode = config.edgecolor isa AbstractDict ? :by_edge : :uniform
    defaultedgecolor = _resolve_color(
        _resolve_defaultedgecolor(
            config.edgecolor,
            config.defaultedgecolor,
            edgecolor_mode,
        ),
    )
    edgecolors = Vector{Makie.RGBAf}(undef, edge_count(phylogeny))
    minor_edgecolors = Makie.RGBAf[]

    if edgecolor_mode == :by_edge
        for (edge_index, edge) in enumerate(edges(phylogeny))
            edgecolor = _resolve_color(
                get(
                    config.edgecolor,
                    edge_id(edge),
                    _resolve_defaultedgecolor(
                        config.edgecolor,
                        config.defaultedgecolor,
                        edgecolor_mode,
                    ),
                ),
            )
            edgecolors[edge_index] = edgecolor
            !is_major(edge) && push!(minor_edgecolors, edgecolor)
        end
        return (edgecolors = edgecolors, minor_edgecolors = minor_edgecolors, defaultedgecolor = defaultedgecolor)
    end

    uniform_edgecolor = _resolve_color(config.edgecolor)
    majorhybridedgecolor = _resolve_color(config.majorhybridedgecolor)
    minorhybridedgecolor = _resolve_color(config.minorhybridedgecolor)

    for (edge_index, edge) in enumerate(edges(phylogeny))
        edgecolor = uniform_edgecolor
        is_hybrid(edge) && (edgecolor = majorhybridedgecolor)
        !is_major(edge) && (edgecolor = minorhybridedgecolor)
        edgecolors[edge_index] = edgecolor
        !is_major(edge) && push!(minor_edgecolors, edgecolor)
    end
    return (edgecolors = edgecolors, minor_edgecolors = minor_edgecolors, defaultedgecolor = defaultedgecolor)
end

function compute_edge_widths(
        prepared_phylogeny::PreparedPhylogeny,
        config::PhylogenyPlotConfig,
    )::NamedTuple{(:edgewidths, :minor_edgewidths)}
    phylogeny = prepared_phylogeny.phylogeny
    edgewidths = Float32[]
    minor_edgewidths = Float32[]

    if _resolve_edgewidth_mode(config.edgewidth) == :uniform
        resolved_width = Float32(config.edgewidth)
        for edge in edges(phylogeny)
            push!(edgewidths, resolved_width)
            !is_major(edge) && push!(minor_edgewidths, resolved_width)
        end
        return (edgewidths = edgewidths, minor_edgewidths = minor_edgewidths)
    end

    for edge in edges(phylogeny)
        resolved_width = haskey(config.edgewidth, edge_id(edge)) ?
            Float32(config.edgewidth[edge_id(edge)]) : 1.0f0
        push!(edgewidths, resolved_width)
        !is_major(edge) && push!(minor_edgewidths, resolved_width)
    end
    return (edgewidths = edgewidths, minor_edgewidths = minor_edgewidths)
end

function compute_segment_points(
        x_lo::AbstractVector{<:Real},
        x_hi::AbstractVector{<:Real},
        y_lo::AbstractVector{<:Real},
        y_hi::AbstractVector{<:Real},
    )::Vector{Makie.Point2f}
    points = Vector{Makie.Point2f}(undef, 2 * length(x_lo))
    for index in eachindex(x_lo)
        points[(2 * index) - 1] = Makie.Point2f(Float32(x_lo[index]), Float32(y_lo[index]))
        points[2 * index] = Makie.Point2f(Float32(x_hi[index]), Float32(y_hi[index]))
    end
    return points
end

function compute_minor_edge_style(minorlinetype)
    if minorlinetype isa Symbol &&
            minorlinetype in (:solid, :dash, :dot, :dashdot, :dashdotdot)
        return (linestyle = minorlinetype, render_visible = true)
    end

    normalized = if minorlinetype isa Symbol
        lowercase(String(minorlinetype))
    elseif minorlinetype isa AbstractString
        lowercase(String(minorlinetype))
    else
        minorlinetype
    end

    normalized in (0, "0", "blank") && return (linestyle = nothing, render_visible = false)
    normalized in (1, "1", "solid") && return (linestyle = :solid, render_visible = true)
    normalized in (2, "2", "dash", "dashed") && return (linestyle = :dash, render_visible = true)
    normalized in (3, "3", "dot", "dotted") && return (linestyle = :dot, render_visible = true)
    normalized in (4, "4", "dotdash", "dashdot") &&
        return (linestyle = :dashdot, render_visible = true)
    normalized in (5, "5", "longdash") && return (linestyle = :dash, render_visible = true)
    normalized in (6, "6", "twodash", "dashdotdot") &&
        return (linestyle = :dashdotdot, render_visible = true)

    return (linestyle = minorlinetype, render_visible = true)
end

function _segment_channel(
        points::Vector{Makie.Point2f},
        colors::Vector{Makie.RGBAf},
        linewidths::Vector{Float32},
        linestyle,
        render_visible::Bool = true,
    )::SegmentChannel
    if !render_visible || isempty(points)
        return SegmentChannel(Makie.Point2f[], Makie.RGBAf[], Float32[], linestyle)
    end
    return SegmentChannel(points, repeat(colors, inner = 2), repeat(linewidths, inner = 2), linestyle)
end

function _path_channel(
        paths::AbstractVector{EdgePath},
        colors::AbstractVector{Makie.RGBAf},
        linewidths::AbstractVector{<:Real},
        linestyle,
        render_visible::Bool = true,
    )::PathChannel
    points = Makie.Point2f[]
    point_colors = Makie.RGBAf[]
    point_widths = Float32[]
    if render_visible
        for i in eachindex(paths)
            if !isempty(points)
                push!(points, Makie.Point2f(NaN))
                push!(point_colors, colors[i])
                push!(point_widths, linewidths[i])
            end
            append!(points, paths[i].points)
            append!(point_colors, fill(colors[i], length(paths[i].points)))
            append!(point_widths, fill(Float32(linewidths[i]), length(paths[i].points)))
        end
    end
    return PathChannel(points, point_colors, point_widths, linestyle)
end

function compute_segment_channels(
        prepared_phylogeny::PreparedPhylogeny,
        config::PhylogenyPlotConfig,
        layout::LayoutComputation,
    )::NamedTuple{(:edge_segments, :node_bars, :minor_edge_shafts)}
    geometry = layout.geometry
    colors = compute_edge_colors(prepared_phylogeny, config)
    widths = compute_edge_widths(prepared_phylogeny, config)
    node_bar_points = compute_segment_points(
        geometry.node_x,
        geometry.node_x,
        geometry.node_y_lo,
        geometry.node_y_hi,
    )
    minor_edge_style = compute_minor_edge_style(config.minorlinetype)
    return (
        edge_segments = _path_channel(geometry.edge_paths, colors.edgecolors, widths.edgewidths, :solid),
        node_bars = _segment_channel(
            node_bar_points,
            fill(colors.defaultedgecolor, length(geometry.node_x)),
            fill(DEFAULT_NODE_BAR_WIDTH, length(geometry.node_x)),
            :solid,
        ),
        minor_edge_shafts = _path_channel(
            geometry.minor_edge_paths,
            colors.minor_edgecolors,
            widths.minor_edgewidths,
            minor_edge_style.linestyle,
            minor_edge_style.render_visible,
        ),
    )
end

function compute_arrowhead_metrics(
        arrowlen::Real,
        minor_edgewidths::AbstractVector{<:Real},
    )::NamedTuple{(:tiplengths, :tipwidths)}
    base_tiplength = max(0.0f0, DEFAULT_ARROW_PIXEL_SCALE * Float32(arrowlen))
    tiplengths = Float32[]
    tipwidths = Float32[]
    for linewidth in minor_edgewidths
        width_scale = max(1.0f0, sqrt(Float32(linewidth)))
        push!(tiplengths, base_tiplength * width_scale)
        push!(tipwidths, base_tiplength * DEFAULT_ARROW_WIDTH_RATIO * width_scale)
    end
    return (tiplengths = tiplengths, tipwidths = tipwidths)
end

function compute_arrowhead_channel(
        paths::AbstractVector{EdgePath},
        colors::AbstractVector{Makie.RGBAf},
        tiplengths::AbstractVector{<:Real},
        tipwidths::AbstractVector{<:Real},
        render_visible::Bool,
    )::ArrowheadSpecChannel
    startpoints = Makie.Point2f[path.startpoint for path in paths]
    endpoints = Makie.Point2f[path.endpoint for path in paths]
    typed_tiplengths = Float32.(tiplengths)
    typed_tipwidths = Float32.(tipwidths)
    if !render_visible || isempty(startpoints)
        return ArrowheadSpecChannel(
            Makie.RGBAf[],
            Makie.RGBAf[],
            DEFAULT_ARROW_STROKEWIDTH,
            Int[],
            Makie.Point2f[],
            Makie.Point2f[],
            Makie.Point2f[],
            Float32[],
            Float32[],
        )
    end

    render_colors = Makie.RGBAf[]
    render_source_indices = Int[]
    render_startpoints = Makie.Point2f[]
    render_endpoints = Makie.Point2f[]
    render_directionpoints = Makie.Point2f[]
    render_tiplengths = Float32[]
    render_tipwidths = Float32[]
    for index in eachindex(startpoints)
        if typed_tiplengths[index] <= 0 || typed_tipwidths[index] <= 0
            continue
        end
        push!(render_source_indices, index)
        push!(render_startpoints, startpoints[index])
        push!(render_endpoints, endpoints[index])
        push!(render_directionpoints, paths[index].points[end - 1])
        push!(render_tiplengths, typed_tiplengths[index])
        push!(render_tipwidths, typed_tipwidths[index])
        push!(render_colors, colors[index])
    end
    return ArrowheadSpecChannel(
        render_colors,
        copy(render_colors),
        DEFAULT_ARROW_STROKEWIDTH,
        render_source_indices,
        render_startpoints,
        render_endpoints,
        render_directionpoints,
        render_tiplengths,
        render_tipwidths,
    )
end

compute_xy_alignment(adj) = (convert(Float32, adj), 0.5) # default method
function compute_xy_alignment(adj::AbstractVector)
    length(adj) == 2 || error("adjustment vectors must contain exactly 2 values")
    return (convert(Float32, adj[1]), convert(Float32, adj[2]))
end
function compute_xy_alignment(adj::Tuple)
    length(adj) == 2 || error("adjustment tuples must contain exactly 2 values")
    return (convert(Float32, adj[1]), convert(Float32, adj[2]))
end

    # function compute_text_sizes(text_cex, count::Integer)::Vector{Float32}
    #     count == 0 && return Float32[]
    #
    #     if text_cex isa Union{AbstractVector, Tuple}
    #         length(text_cex) > 0 ||
    #             throw(ArgumentError("text size vectors must contain at least 1 value"))
    #         return [
    #             DEFAULT_TEXT_SIZE * Float32(text_cex[mod1(index, length(text_cex))]) for
    #                 index in 1:count
    #         ]
    #     end
    #
    #     return fill(DEFAULT_TEXT_SIZE * Float32(text_cex), count)
    # end

function compute_text_sizes(fontsize, count::Integer)::Vector{Float32}
    count == 0 && return Float32[]

    if fontsize isa Union{AbstractVector, Tuple}
        length(fontsize) > 0 ||
            throw(ArgumentError("fontsize vectors must contain at least 1 value"))
        return [
            Float32(fontsize[mod1(index, length(fontsize))]) for
                index in 1:count
        ]
    end

    return fill(Float32(fontsize), count)
end

function _default_text_sizes(count::Integer)::Vector{Float32}
    count == 0 && return Float32[]
    return fill(DEFAULT_TEXT_SIZE, count)
end

function _table_positions(
        table::DataFrames.AbstractDataFrame,
        rows,
        x_offset::Real = 0.0,
    )::Vector{Makie.Point2f}
    positions = Makie.Point2f[]
    for row in rows
        push!(
            positions,
            Makie.Point2f(
                Float32(table[row, :x]) + Float32(x_offset),
                Float32(table[row, :y]),
            ),
        )
    end
    return positions
end

function _table_strings(
        table::DataFrames.AbstractDataFrame,
        rows,
        column::Symbol,
    )::Vector{String}
    return [String(table[row, column]) for row in rows]
end

function compute_text_channel(
        table::DataFrames.AbstractDataFrame,
        rows,
        text_column::Symbol,
        color::Makie.RGBAf,
        fontsize::AbstractVector{<:Real},
        align,
        font,
        x_offset::Real = 0.0,
    )::TextChannel
    strings = _table_strings(table, rows, text_column)
    length(strings) == length(fontsize) ||
        error("fontsize must provide exactly 1 value per rendered text entry")
    return TextChannel(
        _table_positions(table, rows, x_offset),
        strings,
        fill(color, length(strings)),
        Float32.(fontsize),
        align,
        font,
    )
end

function _empty_text_channel(align, font = nothing)::TextChannel
    return TextChannel(
        Makie.Point2f[],
        String[],
        Makie.RGBAf[],
        Float32[],
        align,
        font,
    )
end

function _maybe_text_channel(build::Function, show::Bool, align, font)::TextChannel
    return show ? build() : _empty_text_channel(align, font)
end

function compute_text_channels(
        config::PhylogenyPlotConfig,
        layout::LayoutComputation,
    )::NamedTuple{
        (
            :leaf_labels,
            :internal_node_names,
            :node_numbers,
            :node_labels,
            :edge_labels,
            :edge_lengths,
            :minor_gamma_labels,
            :major_gamma_labels,
            :edge_numbers,
        ),
    }
    node_table = layout.annotations.node_data
    edge_table = layout.annotations.edge_data
    leaf_rows = findall(node_table.lea)
    internal_rows = findall(.!node_table.lea)
    leaf_labels = _maybe_text_channel(config.showleaflabel, (:left, :center), :italic) do
        compute_text_channel(
            node_table,
            leaf_rows,
            :name,
            _resolve_color("black"),
            # compute_text_sizes(config.leafcex, length(leaf_rows)),
            compute_text_sizes(config.leaffontsize, length(leaf_rows)),
            (:left, :center),
            :italic,
            config.leafoffset,
        )
    end

    internal_node_names = _maybe_text_channel(config.shownodelabel, (0.5, 0.0), :italic) do
        compute_text_channel(
            node_table,
            internal_rows,
            :name,
            _resolve_color("black"),
            # compute_text_sizes(config.leafcex, length(internal_rows)),
            compute_text_sizes(config.leaffontsize, length(internal_rows)),
            (0.5, 0.0),
            :italic,
        )
    end

    node_number_align = compute_xy_alignment(1)
    node_numbers = _maybe_text_channel(config.shownodenumber, node_number_align, nothing) do
        compute_text_channel(
            node_table,
            axes(node_table, 1),
            :num,
            _resolve_color("black"),
            _default_text_sizes(size(node_table, 1)),
            node_number_align,
            nothing,
        )
    end

    nodelabeladj = compute_xy_alignment(config.nodelabeladj)
    node_labels = _maybe_text_channel(layout.annotations.labelnodes, nodelabeladj, nothing) do
        compute_text_channel(
            node_table,
            axes(node_table, 1),
            :lab,
            _resolve_color(config.nodelabelcolor),
            # compute_text_sizes(config.nodecex, size(node_table, 1)),
            compute_text_sizes(config.nodefontsize, size(node_table, 1)),
            nodelabeladj,
            nothing,
        )
    end

    edgelabeladj = compute_xy_alignment(config.edgelabeladj)
    edge_labels = _maybe_text_channel(layout.annotations.labeledges, edgelabeladj, nothing) do
        compute_text_channel(
            edge_table,
            axes(edge_table, 1),
            :lab,
            _resolve_color(config.edgelabelcolor),
            # compute_text_sizes(config.edgecex, size(edge_table, 1)),
            compute_text_sizes(config.edgefontsize, size(edge_table, 1)),
            edgelabeladj,
            nothing,
        )
    end

    edge_lengths = _maybe_text_channel(config.showedgelength, (0.5, 1.0), nothing) do
        compute_text_channel(
            edge_table,
            axes(edge_table, 1),
            :len,
            _resolve_color("black"),
            _default_text_sizes(size(edge_table, 1)),
            (0.5, 1.0),
            nothing,
        )
    end

    minor_gamma_rows = findall(edge_table.hyb .& edge_table.min)
    major_gamma_rows = findall(edge_table.hyb .& .!edge_table.min)
    minor_gamma_labels = _maybe_text_channel(config.showgamma, (0.5, 1.0), nothing) do
        compute_text_channel(
            edge_table,
            minor_gamma_rows,
            :gam,
            _resolve_color(config.minorhybridedgecolor),
            _default_text_sizes(length(minor_gamma_rows)),
            (0.5, 1.0),
            nothing,
        )
    end
    major_gamma_labels = _maybe_text_channel(config.showgamma, (0.5, 1.0), nothing) do
        compute_text_channel(
            edge_table,
            major_gamma_rows,
            :gam,
            _resolve_color(config.majorhybridedgecolor),
            _default_text_sizes(length(major_gamma_rows)),
            (0.5, 1.0),
            nothing,
        )
    end
    edge_numbers = _maybe_text_channel(config.showedgenumber, (0.5, 0.0), nothing) do
        compute_text_channel(
            edge_table,
            axes(edge_table, 1),
            :num,
            _resolve_color(config.edgenumbercolor),
            _default_text_sizes(size(edge_table, 1)),
            (0.5, 0.0),
            nothing,
        )
    end

    return (
        leaf_labels = leaf_labels,
        internal_node_names = internal_node_names,
        node_numbers = node_numbers,
        node_labels = node_labels,
        edge_labels = edge_labels,
        edge_lengths = edge_lengths,
        minor_gamma_labels = minor_gamma_labels,
        major_gamma_labels = major_gamma_labels,
        edge_numbers = edge_numbers,
    )
end

function compute_data_limits(
        config::PhylogenyPlotConfig,
        extent::PlotExtent,
    )::Makie.Rect3d
    if isnothing(config.xlim)
        xlim = (extent.xmin, extent.xmax)
    else
        res = validate_limit_pair(config.xlim, extent.xlim_error_message)
        xlim = (Float64(res[1]), Float64(res[2]))
    end
    if isnothing(config.ylim)
        ylim = (extent.ymin, extent.ymax)
    else
        res = validate_limit_pair(config.ylim, extent.ylim_error_message)
        ylim = (Float64(res[1]), Float64(res[2]))
    end
    return Makie.Rect3d(
        Makie.Point3d(xlim[1], ylim[1], 0.0),
        Makie.Vec3d(xlim[2] - xlim[1], ylim[2] - ylim[1], 0.0),
    )
end

function compute_primitive_channels(
        prepared_phylogeny::PreparedPhylogeny,
        config::PhylogenyPlotConfig,
        layout::LayoutComputation,
    )::PrimitiveChannels
    segment_channels = compute_segment_channels(prepared_phylogeny, config, layout)
    colors = compute_edge_colors(prepared_phylogeny, config)
    widths = compute_edge_widths(prepared_phylogeny, config)
    minor_edge_style = compute_minor_edge_style(config.minorlinetype)
    arrow_paths = minor_edge_style.render_visible ? copy(layout.geometry.minor_edge_paths) : EdgePath[]
    arrow_colors = minor_edge_style.render_visible ? copy(colors.minor_edgecolors) : Makie.RGBAf[]
    arrow_widths = minor_edge_style.render_visible ? copy(widths.minor_edgewidths) : Float32[]
    if config.curved == :both
        for (i, current_edge) in enumerate(edges(prepared_phylogeny.phylogeny))
            is_major(current_edge) && is_hybrid(current_edge) || continue
            push!(arrow_paths, layout.geometry.edge_paths[i])
            push!(arrow_colors, colors.edgecolors[i])
            push!(arrow_widths, widths.edgewidths[i])
        end
    end
    arrow_metrics = compute_arrowhead_metrics(config.arrowlen, arrow_widths)
    arrowheads = compute_arrowhead_channel(
        arrow_paths,
        arrow_colors,
        arrow_metrics.tiplengths,
        arrow_metrics.tipwidths,
        true,
    )
    text_channels = compute_text_channels(config, layout)
    return PrimitiveChannels(
        segment_channels.edge_segments,
        segment_channels.node_bars,
        segment_channels.minor_edge_shafts,
        arrowheads,
        text_channels.leaf_labels,
        text_channels.internal_node_names,
        text_channels.node_numbers,
        text_channels.node_labels,
        text_channels.edge_labels,
        text_channels.edge_lengths,
        text_channels.minor_gamma_labels,
        text_channels.major_gamma_labels,
        text_channels.edge_numbers,
        compute_data_limits(config, layout.extent),
    )
end
