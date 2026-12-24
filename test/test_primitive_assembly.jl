const PRIMITIVE_ASSEMBLY_NEWICK =
    "(((A:.2,(B:.1)#H1:.1::0.9):.1,(C:.11,#H1:.01::0.1):.19):.1,D:.4);"
const PRIMITIVE_ASSEMBLY_ALT_NEWICK =
    "((A:1,(B:0.5)#H1:0.5):1,(#H1:0.5,C:1):1);"

function _primitive_assembly_plot(; kwargs...)
    CairoMakie.activate!()
    surface = Makie.plot(
        parsephylogeny(NewickFormat(), PRIMITIVE_ASSEMBLY_NEWICK);
        useedgelength = true,
        showgamma = true,
        style = :fulltree,
        kwargs...,
    )
    return surface.plot
end

function _primitive_assembly_outputs(plot)
    return getfield(PhyloMakie, :register_phylo_graph!)(plot)
end

function _primitive_assembly_children(plot)::NamedTuple
    @test length(plot.plots) == 15
    return (
        edge_segments = plot.plots[1],
        node_bars = plot.plots[2],
        minor_edge_shafts = plot.plots[3],
        hybrid_arrowheads = plot.plots[4],
        edge_images = plot.plots[5],
        node_images = plot.plots[6],
        leaf_labels = plot.plots[7],
        internal_node_names = plot.plots[8],
        node_numbers = plot.plots[9],
        node_labels = plot.plots[10],
        edge_labels = plot.plots[11],
        edge_lengths = plot.plots[12],
        minor_gamma_labels = plot.plots[13],
        major_gamma_labels = plot.plots[14],
        edge_numbers = plot.plots[15],
    )
end

function _primitive_child_ids(plot)::Vector{UInt}
    return objectid.(plot.plots)
end

function _assert_segment_child_matches_outputs(plot, child, outputs)::Nothing
    @test isequal(child[1][], plot[outputs.points][])
    @test child.color[] == plot[outputs.colors][]
    @test child.linewidth[] == plot[outputs.linewidths][]
    return nothing
end

function _assert_arrowhead_child_matches_outputs(plot, child, outputs)::Nothing
    @test child[1][] == plot[outputs.meshes][]
    @test child.color[] == plot[outputs.colors][]
    @test child.strokecolor[] == plot[outputs.strokecolors][]
    @test child.strokewidth[] == plot[outputs.strokewidth][]
    return nothing
end

function _assert_image_child_matches_outputs(plot, child, outputs)::Nothing
    @test child[1][] == plot[outputs.positions][]
    @test child.marker[] == plot[outputs.render_markers][]
    @test child.markersize[] == plot[outputs.markersizes][]
    @test child.marker_offset[] == plot[outputs.marker_offsets][]
    return nothing
end

function _assert_text_child_matches_outputs(plot, child, outputs)::Nothing
    @test child[1][] == plot[outputs.positions][]
    @test child.text[] == plot[outputs.strings][]
    @test child.color[] == plot[outputs.colors][]
    @test child.fontsize[] == plot[outputs.fontsizes][]
    @test child.align[] == plot[outputs.align][]
    return nothing
end

function _assert_children_match_outputs(plot, outputs)::Nothing
    children = _primitive_assembly_children(plot)
    primitive_outputs = outputs.primitive_outputs
    text_outputs = outputs.text_outputs

    _assert_segment_child_matches_outputs(
        plot,
        children.edge_segments,
        primitive_outputs.edge_segments,
    )
    _assert_segment_child_matches_outputs(plot, children.node_bars, primitive_outputs.node_bars)
    _assert_segment_child_matches_outputs(
        plot,
        children.minor_edge_shafts,
        primitive_outputs.minor_edge_shafts,
    )
    _assert_arrowhead_child_matches_outputs(
        plot,
        children.hybrid_arrowheads,
        primitive_outputs.hybrid_arrowheads,
    )
    _assert_image_child_matches_outputs(plot, children.edge_images, primitive_outputs.edge_images)
    _assert_image_child_matches_outputs(plot, children.node_images, primitive_outputs.node_images)

    _assert_text_child_matches_outputs(plot, children.leaf_labels, text_outputs.leaf_labels)
    _assert_text_child_matches_outputs(
        plot,
        children.internal_node_names,
        text_outputs.internal_node_names,
    )
    _assert_text_child_matches_outputs(plot, children.node_numbers, text_outputs.node_numbers)
    _assert_text_child_matches_outputs(plot, children.node_labels, text_outputs.node_labels)
    _assert_text_child_matches_outputs(plot, children.edge_labels, text_outputs.edge_labels)
    _assert_text_child_matches_outputs(plot, children.edge_lengths, text_outputs.edge_lengths)
    _assert_text_child_matches_outputs(
        plot,
        children.minor_gamma_labels,
        text_outputs.minor_gamma_labels,
    )
    _assert_text_child_matches_outputs(
        plot,
        children.major_gamma_labels,
        text_outputs.major_gamma_labels,
    )
    _assert_text_child_matches_outputs(plot, children.edge_numbers, text_outputs.edge_numbers)
    return nothing
end

@testset "Stable primitive assembly" begin
    CairoMakie.activate!()

    @testset "child primitive inventory and graph-node wiring" begin
        plot = _primitive_assembly_plot()
        outputs = _primitive_assembly_outputs(plot)
        children = _primitive_assembly_children(plot)

        @test children.edge_segments isa Makie.Lines
        @test children.node_bars isa Makie.LineSegments
        @test children.minor_edge_shafts isa Makie.Lines
        @test children.hybrid_arrowheads isa Makie.Poly
        @test children.edge_images isa Makie.Scatter
        @test children.node_images isa Makie.Scatter
        @test all(child -> child isa Makie.Text, plot.plots[7:15])
        @test !any(child -> child isa Makie.Arrows2D, plot.plots)
        @test children.hybrid_arrowheads.space[] == :pixel
        @test children.hybrid_arrowheads.xautolimits[] == false
        @test children.hybrid_arrowheads.yautolimits[] == false
        @test children.edge_images.markerspace[] == :pixel
        @test children.node_images.markerspace[] == :pixel
        @test children.edge_images.space[] == :data
        @test children.node_images.space[] == :data
        @test isempty(plot[outputs.primitive_outputs.edge_images.images][])
        @test isempty(plot[outputs.primitive_outputs.node_images.images][])
        @test length(children.edge_images.marker[]) == 1
        @test length(children.node_images.marker[]) == 1
        @test size(only(children.edge_images.marker[])) == (1, 1)
        @test size(only(children.node_images.marker[])) == (1, 1)
        @test Makie.boundingbox(plot) == Makie.data_limits(plot)

        _assert_children_match_outputs(plot, outputs)
        @test children.leaf_labels.font[] == plot[outputs.text_outputs.leaf_labels.font][]
        @test children.internal_node_names.font[] ==
            plot[outputs.text_outputs.internal_node_names.font][]
        @test plot[outputs.text_outputs.node_numbers.font][] === nothing
        @test !isnothing(children.node_numbers.font[])
    end

    @testset "Makie.update! keeps child identity and updates graph-driven arguments" begin
        plot = _primitive_assembly_plot()
        outputs = _primitive_assembly_outputs(plot)
        children = _primitive_assembly_children(plot)
        original_child_ids = _primitive_child_ids(plot)

        before_colors = copy(children.edge_segments.color[])
        Makie.update!(plot; edgecolor = "firebrick")
        @test _primitive_child_ids(plot) == original_child_ids
        @test children.edge_segments.color[] != before_colors
        _assert_children_match_outputs(plot, outputs)

        before_widths = copy(children.edge_segments.linewidth[])
        Makie.update!(plot; edgewidth = 4.0)
        @test _primitive_child_ids(plot) == original_child_ids
        @test children.edge_segments.linewidth[] != before_widths
        @test children.edge_segments.linewidth[] ==
            plot[outputs.primitive_outputs.edge_segments.linewidths][]
        _assert_children_match_outputs(plot, outputs)

        before_arrowheads = copy(children.hybrid_arrowheads[1][])
        Makie.update!(plot; style = :majortree)
        @test _primitive_child_ids(plot) == original_child_ids
        @test children.hybrid_arrowheads[1][] != before_arrowheads
        @test isempty(children.hybrid_arrowheads[1][])
        _assert_children_match_outputs(plot, outputs)

        before_points = copy(children.edge_segments[1][])
        Makie.update!(
            plot;
            arg1 = parsephylogeny(NewickFormat(), PRIMITIVE_ASSEMBLY_ALT_NEWICK),
        )
        @test _primitive_child_ids(plot) == original_child_ids
        @test children.edge_segments[1][] != before_points
        _assert_children_match_outputs(plot, outputs)

        Makie.update!(plot; xlim = (0.0, 5.0), ylim = (-1.0, 4.0))
        @test _primitive_child_ids(plot) == original_child_ids
        @test Makie.data_limits(plot) == plot[outputs.primitive_outputs.data_limits][]
    end

    @testset "hidden layers remain stable empty primitives" begin
        plot = _primitive_assembly_plot(
            showleaflabel = false,
            shownodelabel = false,
            minorlinetype = "blank",
        )
        outputs = _primitive_assembly_outputs(plot)
        children = _primitive_assembly_children(plot)
        original_child_ids = _primitive_child_ids(plot)

        @test isempty(children.minor_edge_shafts[1][])
        @test isempty(children.hybrid_arrowheads[1][])
        @test isempty(children.leaf_labels[1][])
        @test isempty(children.internal_node_names[1][])
        @test isempty(children.edge_images[1][])
        @test isempty(children.node_images[1][])
        @test plot[outputs.text_outputs.leaf_labels.font][] == :italic
        @test plot[outputs.text_outputs.internal_node_names.font][] == :italic
        @test children.leaf_labels.font[] == :italic
        @test children.internal_node_names.font[] == :italic

        Makie.update!(plot; showleaflabel = true, shownodelabel = true, minorlinetype = :dash)
        @test _primitive_child_ids(plot) == original_child_ids
        @test !isempty(children.minor_edge_shafts[1][])
        @test !isempty(children.hybrid_arrowheads[1][])
        @test !isempty(children.leaf_labels[1][])
        @test !isempty(children.internal_node_names[1][])
        _assert_children_match_outputs(plot, outputs)
    end

    @testset "recipe and primitive assembly bypass old render scaffold" begin
        recipe_source = read(joinpath(@__DIR__, "..", "src", "recipe.jl"), String)
        assembly_source =
            read(joinpath(@__DIR__, "..", "src", "primitive_assembly.jl"), String)
        onany_call = "Makie" * ".onany"
        rebuild_guard = "is" * "_rebuilding"
        empty_children = "empty!" * "(plot.plots)"
        delete_call = "delete" * "!("
        render_call = "render" * "_plot!"
        render_layers = "Plot" * "RenderLayers"
        arrows_call = "arrows" * "2d!"

        @test !occursin(onany_call, recipe_source)
        @test !occursin(rebuild_guard, recipe_source)
        @test !occursin(empty_children, recipe_source)
        @test !occursin(delete_call, recipe_source)
        @test !occursin(render_call, recipe_source)
        @test !occursin(render_layers, assembly_source)
        @test !occursin(render_call, assembly_source)
        @test !occursin(arrows_call, assembly_source)
    end
end
