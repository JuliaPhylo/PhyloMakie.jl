const SUPPORTED_STYLE_SYMBOLS = (:fulltree, :majortree)

const SUPPORTED_PHYLOGENY_PLOT_ATTRIBUTES = (
    :clip_planes,
    :useedgelength,
    :showleaflabel,
    :shownodelabel,
    :shownodenumber,
    :showedgelength,
    :showedgenumber,
    :showgamma,
    :edgecolor,
    :defaultedgecolor,
    :majorhybridedgecolor,
    :minorhybridedgecolor,
    :edgewidth,
    :minorlinetype,
    :arrowlen,
    :nodelabel,
    :edgelabel,
    :nodeimages,
    :edgeimages,
    # :nodecex,
    # :edgecex,
    :nodefontsize,
    :edgefontsize,
    :nodelabelcolor,
    :edgelabelcolor,
    :edgenumbercolor,
    :nodelabeladj,
    :edgelabeladj,
    :leafoffset,
    # :leafcex,
    :leaffontsize,
    :xlim,
    :ylim,
    :style,
    :curved,
    :bend,
    :nodeplacement,
)

struct PhylogenyPlotConfig{
        TXLimits,
        TYLimits,
        TLeafOffset,
        # TLeafScale,
        # TNodeScale,
        # TEdgeScale,
        TLeafFontSize,
        TNodeFontSize,
        TEdgeFontSize,
        TNodeColor,
        TEdgeColor,
        TEdgeNumberColor,
        TNodeAlign,
        TEdgeAlign,
        TEdgeColorInput,
        TDefaultEdgeColor,
        TMajorHybridColor,
        TMinorHybridColor,
        TMinorLineType,
        TArrowLength,
        TEdgeWidthInput,
    }
    useedgelength::Bool
    showleaflabel::Bool
    shownodelabel::Bool
    shownodenumber::Bool
    showedgelength::Bool
    showedgenumber::Bool
    showgamma::Bool
    edgecolor::TEdgeColorInput
    defaultedgecolor::TDefaultEdgeColor
    majorhybridedgecolor::TMajorHybridColor
    minorhybridedgecolor::TMinorHybridColor
    edgewidth::TEdgeWidthInput
    minorlinetype::TMinorLineType
    arrowlen::TArrowLength
    nodelabel::DataFrame
    edgelabel::DataFrame
    # nodecex::TNodeScale
    # edgecex::TEdgeScale
    nodefontsize::TNodeFontSize
    edgefontsize::TEdgeFontSize
    nodelabelcolor::TNodeColor
    edgelabelcolor::TEdgeColor
    edgenumbercolor::TEdgeNumberColor
    nodelabeladj::TNodeAlign
    edgelabeladj::TEdgeAlign
    leafoffset::TLeafOffset
    # leafcex::TLeafScale
    leaffontsize::TLeafFontSize
    xlim::TXLimits
    ylim::TYLimits
    style::Symbol
    curved::Symbol
    bend::Float64
    nodeplacement::Symbol
end

function _normalize_dataframe(table::AbstractDataFrame)::DataFrame
    return DataFrame(table; copycols = true)
end

function _normalize_style(style::Symbol)::Symbol
    if style in SUPPORTED_STYLE_SYMBOLS
        return style
    end
    @warn "Style $style is unknown. Defaulted to :fulltree."
    return :fulltree
end

function _resolve_defaultedgecolor(edgecolor, defaultedgecolor, edgecolor_mode::Symbol)
    if edgecolor_mode == :by_edge
        return isnothing(defaultedgecolor) ? "black" : string(defaultedgecolor)
    end
    return isnothing(defaultedgecolor) ? edgecolor : defaultedgecolor
end

function _resolve_edgewidth_mode(edgewidth)::Symbol
    if edgewidth isa Number
        return :uniform
    elseif edgewidth isa AbstractDict
        valtype(edgewidth) <: Number || error("edgewidth should be numerical")
        return :by_edge
    else
        throw(
            ArgumentError(
                "edgewidth should be a number or an AbstractDict with numerical values.",
            ),
        )
    end
end

function resolve_plot_config(;
        useedgelength::Bool = false,
        showleaflabel::Bool = true,
        shownodelabel::Bool = false,
        shownodenumber::Bool = false,
        showedgelength::Bool = false,
        showedgenumber::Bool = false,
        showgamma::Bool = false,
        edgecolor = "black",
        defaultedgecolor = nothing,
        majorhybridedgecolor::AbstractString = "deepskyblue4",
        minorhybridedgecolor::AbstractString = "deepskyblue",
        edgewidth = 1,
        minorlinetype = nothing,
        arrowlen = nothing,
        nodelabel::AbstractDataFrame = DataFrame(),
        edgelabel::AbstractDataFrame = DataFrame(),
        # nodecex = 1,
        # edgecex = 1,
        nodefontsize = 16.0f0,
        edgefontsize = 16.0f0,
        nodelabelcolor = "black",
        edgelabelcolor = "black",
        edgenumbercolor = "grey",
        nodelabeladj = 1,
        edgelabeladj = [0.5, 0],
        leafoffset = 0,
        # leafcex = 1,
        leaffontsize = 16.0f0,
        xlim = nothing,
        ylim = nothing,
        style::Symbol = :fulltree,
        curved::Symbol = :none,
        bend::Real = 0.3,
        nodeplacement::Symbol = :child_midpoint,
    )::PhylogenyPlotConfig
    curved in (:none, :minor, :both) ||
        throw(ArgumentError("curved must be :none, :minor, or :both"))
    nodeplacement in (:child_midpoint, :descendant_weighted) ||
        throw(ArgumentError("nodeplacement must be :child_midpoint or :descendant_weighted"))
    resolved_bend = Float64(bend)
    isfinite(resolved_bend) && resolved_bend >= 0 ||
        throw(ArgumentError("bend must be finite and nonnegative"))
    _resolve_edgewidth_mode(edgewidth)
    resolved_style = _normalize_style(style)
    resolved_arrowlen =
        isnothing(arrowlen) ? (style == :majortree ? 0 : 0.1) : arrowlen
    resolved_minorlinetype =
        isnothing(minorlinetype) ? (style == :majortree ? "solid" : "longdash") : minorlinetype

    return PhylogenyPlotConfig(
        useedgelength,
        showleaflabel,
        shownodelabel,
        shownodenumber,
        showedgelength,
        showedgenumber,
        showgamma,
        edgecolor,
        defaultedgecolor,
        majorhybridedgecolor,
        minorhybridedgecolor,
        edgewidth,
        resolved_minorlinetype,
        resolved_arrowlen,
        _normalize_dataframe(nodelabel),
        _normalize_dataframe(edgelabel),
        # nodecex,
        # edgecex,
        nodefontsize,
        edgefontsize,
        nodelabelcolor,
        edgelabelcolor,
        edgenumbercolor,
        nodelabeladj,
        edgelabeladj,
        leafoffset,
        # leafcex,
        leaffontsize,
        xlim,
        ylim,
        resolved_style,
        curved,
        resolved_bend,
        nodeplacement,
    )
end

function validate_limit_pair(limit, helper_message::AbstractString)
    if !applicable(length, limit) || length(limit) != 2
        error(helper_message)
    end
    return limit
end

function with_plot_config_limits(config::PhylogenyPlotConfig, xlim, ylim)::PhylogenyPlotConfig
    return PhylogenyPlotConfig(
        config.useedgelength,
        config.showleaflabel,
        config.shownodelabel,
        config.shownodenumber,
        config.showedgelength,
        config.showedgenumber,
        config.showgamma,
        config.edgecolor,
        config.defaultedgecolor,
        config.majorhybridedgecolor,
        config.minorhybridedgecolor,
        config.edgewidth,
        config.minorlinetype,
        config.arrowlen,
        config.nodelabel,
        config.edgelabel,
        # config.nodecex,
        # config.edgecex,
        config.nodefontsize,
        config.edgefontsize,
        config.nodelabelcolor,
        config.edgelabelcolor,
        config.edgenumbercolor,
        config.nodelabeladj,
        config.edgelabeladj,
        config.leafoffset,
        # config.leafcex,
        config.leaffontsize,
        xlim,
        ylim,
        config.style,
        config.curved,
        config.bend,
        config.nodeplacement,
    )
end
