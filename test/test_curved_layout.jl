const CURVED_LAYOUT_NEWICK = "(((A:.2,(B:.1)#H1:.1::0.9):.1,(C:.11,#H1:.01::0.1):.19):.1,D:.4);"

function _feature_geometry(phylogeny::AbstractPhylogeny; kwargs...)
    return PhyloMakie.compute_phylogeny_geometry(
        PhyloMakie.prepare_for_layout(phylogeny),
        PhyloMakie.resolve_plot_config(; kwargs...),
    )
end

@testset "Curved edges and independent node placement" begin
    @testset "Options and validation" begin
        config = PhyloMakie.resolve_plot_config()
        @test config.curved == :none
        @test config.bend == 0.3
        @test config.nodeplacement == :child_midpoint
        selected = PhyloMakie.resolve_plot_config(
            curved = :both, bend = 0.7, nodeplacement = :descendant_weighted,
        )
        limited = PhyloMakie.with_plot_config_limits(selected, (0, 5), (0, 5))
        @test (limited.curved, limited.bend, limited.nodeplacement) ==
            (:both, 0.7, :descendant_weighted)
        @test_throws ArgumentError PhyloMakie.resolve_plot_config(curved = :invalid)
        @test_throws ArgumentError PhyloMakie.resolve_plot_config(nodeplacement = :invalid)
        for bend in (-1, Inf, NaN)
            @test_throws ArgumentError PhyloMakie.resolve_plot_config(; bend)
        end
    end

    @testset "Weighted centroids and unchanged x coordinates" begin
        phylogeny = parsephylogeny(NewickFormat(), "(A,(B,(C,D)));")
        original = _native_phylogeny_snapshot(phylogeny)
        root_i = root_index(phylogeny)
        for style in (:fulltree, :majortree), curved in (:none, :minor, :both)
            midpoint = _feature_geometry(phylogeny; style, curved)
            weighted = _feature_geometry(phylogeny; style, curved, nodeplacement = :descendant_weighted)
            @test midpoint.node_y[root_i] == 1.875
            @test weighted.node_y[root_i] == 2.5
            @test midpoint.node_x == weighted.node_x
            @test weighted.node_x[root_i] == 1
            @test all(path -> isnothing(path.controlpoint), weighted.edge_paths)
            @test isequal(_native_phylogeny_snapshot(phylogeny), original)
        end
        for newick in ("(A,B,C,D);", "((A,B),(C,D));", "((A,B,C),D);")
            alternate = parsephylogeny(NewickFormat(), newick)
            geometry = _feature_geometry(alternate; nodeplacement = :descendant_weighted)
            @test geometry.node_y[root_index(alternate)] == 2.5
        end
        interface_geometry = _feature_geometry(InterfaceTestTree(phylogeny); nodeplacement = :descendant_weighted)
        @test interface_geometry.node_y == _feature_geometry(phylogeny; nodeplacement = :descendant_weighted).node_y
    end

    @testset "Traversal leaves with only minor outgoing edges" begin
        phylogeny = parsephylogeny(
            NewickFormat(),
            "((((((f:0)i7:4)#H1:0::0.5)i8:12,e:4)i9:2)i17:0,((#H1:0::0.5)i11:0)i6:10)i10;",
        )
        for style in (:fulltree, :majortree), curved in (:none, :both)
            geometry = _feature_geometry(phylogeny; style, curved, nodeplacement = :descendant_weighted)
            @test all(isfinite, geometry.node_y)
            @test all(>(0), geometry.node_y)
            @test geometry.ymax >= 3
            @test all(geometry.node_y_lo .<= geometry.node_y)
            @test all(geometry.node_y .<= geometry.node_y_hi)
        end
    end

    @testset "Curve geometry, horizontal bend, and degenerate edges" begin
        path_between = PhyloMakie.hybrid_edge_path
        anchor = PhyloMakie.edge_path_anchor
        for (startpoint, endpoint) in ((Point2d(0, 2), Point2d(2, 2)), (Point2d(2, 2), Point2d(0, 2)))
            path = path_between(startpoint, endpoint, true, 0.3)
            @test path.controlpoint == Point2d(1, 1.7)
            @test anchor(path) ≈ Point2f(1, 1.85)
            @test minimum(path.bounds)[2] ≈ 1.85
            @test first(path.points) == startpoint
            @test last(path.points) == endpoint
            @test length(path.points) > 2
            @test isnothing(path_between(startpoint, endpoint, true, 0).controlpoint)
        end
        forward = path_between(Point2d(0, 0), Point2d(2, 2), true, 0.3)
        backward = path_between(Point2d(2, 0), Point2d(0, 2), true, 0.3)
        @test forward.controlpoint == Point2d(0, 2)
        @test backward.controlpoint == Point2d(0, 0)
        @test anchor(forward) ≈ Point2f(1, 2sqrt(2) - 1)
        @test anchor(backward) ≈ Point2f(1, 3 - 2sqrt(2))
        @test isnothing(path_between(Point2d(1, 1), Point2d(1, 2), true, 0.3).controlpoint)
        @test isnothing(path_between(Point2d(1, 1), Point2d(1, 1), true, 0.3).controlpoint)
    end

    @testset "Curve attachments and shared annotation anchors" begin
        phylogeny = parsephylogeny(NewickFormat(), CURVED_LAYOUT_NEWICK)
        original = _native_phylogeny_snapshot(phylogeny)
        for style in (:fulltree, :majortree), nodeplacement in (:child_midpoint, :descendant_weighted)
            straight = _feature_geometry(phylogeny; style, nodeplacement)
            if nodeplacement == :descendant_weighted
                @test straight.node_y[root_index(phylogeny)] == (style == :fulltree ? 3.0 : 2.5)
            end
            for curved in (:minor, :both)
                geometry = _feature_geometry(phylogeny; style, nodeplacement, curved)
                @test geometry.node_y == straight.node_y
                @test geometry.node_x == straight.node_x
                for (i, current_edge) in enumerate(edges(phylogeny))
                    if is_major(current_edge) && is_hybrid(current_edge) && curved == :both
                        parent_i = node_index(phylogeny, parent_node(phylogeny, current_edge))
                        @test geometry.edge_y_lo[i] == geometry.node_y[parent_i]
                    end
                end
                @test isequal(_native_phylogeny_snapshot(phylogeny), original)
            end
        end
    end

    @testset "Public plots, live updates, annotations, and pixel arrows" begin
        CairoMakie.activate!()
        phylogeny = parsephylogeny(NewickFormat(), CURVED_LAYOUT_NEWICK)
        surface = plot(phylogeny; style = :majortree, arrowlen = 0.1, showgamma = true)
        plot_object = surface.plot
        children_before = objectid.(plot_object.plots)
        old_image = _render_colorbuffer(surface.figure)
        original = _native_phylogeny_snapshot(phylogeny)
        Makie.update!(plot_object; curved = :both, nodeplacement = :descendant_weighted)
        new_image = _render_colorbuffer(surface.figure)
        @test old_image != new_image
        @test objectid.(plot_object.plots) == children_before
        @test isequal(_native_phylogeny_snapshot(phylogeny), original)
        positions = edge_positions(plot_object)
        geometry = plot_object[:phylogeny_geometry][]
        minor_i = 0
        for (i, current_edge) in enumerate(edges(phylogeny))
            path = if is_major(current_edge)
                geometry.edge_paths[i]
            else
                minor_i += 1
                geometry.minor_edge_paths[minor_i]
            end
            @test Point2f(positions.x[i], positions.y[i]) == PhyloMakie.edge_path_anchor(path)
        end
        channels = plot_object[:primitive_channels][]
        @test length(channels.hybrid_arrowheads.endpoints) == count(is_hybrid, edges(phylogeny))
        meshes = plot_object[:hybrid_arrowhead_pixel_meshes][]
        directions = plot_object[:hybrid_arrowhead_pixel_directionpoints][]
        endpoints = plot_object[:hybrid_arrowhead_pixel_endpoints][]
        for i in eachindex(meshes)
            vertices = _arrowhead_vertices(meshes[i])
            axis = vertices[1] - _arrowhead_base_center(vertices)
            tangent = endpoints[i][1:2] - directions[i][1:2]
            @test dot(axis, tangent) / (norm(axis) * norm(tangent)) ≈ 1 atol = 1.0e-4
            @test _arrowhead_pixel_metrics(meshes[i]).length ≈ 8 atol = 0.1
        end
        sizes_before = [_arrowhead_pixel_metrics(mesh).length for mesh in meshes]
        xlims!(surface.axis, -2, 6)
        ylims!(surface.axis, -2, 8)
        _render_colorbuffer(surface.figure)
        sizes_after = [_arrowhead_pixel_metrics(mesh).length for mesh in plot_object[:hybrid_arrowhead_pixel_meshes][]]
        @test sizes_after ≈ sizes_before atol = 0.1
        Makie.update!(plot_object; minorlinetype = "blank")
        @test isempty(plot_object[:primitive_channels][].minor_edge_shafts.points)
        @test length(plot_object[:hybrid_arrowhead_pixel_meshes][]) == count(e -> is_hybrid(e) && is_major(e), edges(phylogeny))
        Makie.update!(plot_object; arrowlen = 0)
        @test isempty(plot_object[:hybrid_arrowhead_pixel_meshes][])

        # All public entrypoints use the same option resolution and geometry.
        direct = phylogenyplot(phylogeny; curved = :both, nodeplacement = :descendant_weighted)
        figure = Figure()
        first_plot = plot!(Axis(figure[1, 1]), phylogeny; curved = :both, nodeplacement = :descendant_weighted)
        second_plot = phylogenyplot!(Axis(figure[1, 2]), phylogeny; curved = :both, nodeplacement = :descendant_weighted)
        @test node_positions(first_plot) == node_positions(second_plot) == node_positions(direct.plot)
        @test edge_positions(first_plot) == edge_positions(second_plot) == edge_positions(direct.plot)
        @test !isempty(_render_colorbuffer(figure))

        image = fill(Makie.RGBAf(1, 0, 0, 1), 3, 3)
        Makie.update!(first_plot; edgeimages = (p, e) -> is_hybrid(e) ? image : nothing)
        edge_table = edge_positions(first_plot)
        @test first_plot[:edge_image_positions][] ==
            Point2f[Point2f(row.x, row.y) for row in eachrow(edge_table) if row.ishybrid]
        Makie.update!(first_plot; curved = :none)
        edge_table = edge_positions(first_plot)
        @test first_plot[:edge_image_positions][] ==
            Point2f[Point2f(row.x, row.y) for row in eachrow(edge_table) if row.ishybrid]
    end

    @testset "Horizontal curves render below their chord and expand limits" begin
        phylogeny = parsephylogeny(
            NewickFormat(),
            "((#H3:1.3,(A:3,((B:1.0)#H3:1,b1:2.0):0.5):1.5):0.3,D:3);",
        )
        figure = Figure(size = (600, 400))
        axis = Axis(figure[1, 1], limits = (0, 6, -2, 5))
        hidedecorations!(axis)
        hidespines!(axis)
        plot_object = plot!(
            axis, phylogeny; style = :majortree,
            nodeplacement = :descendant_weighted, curved = :minor, bend = 6,
            minorhybridedgecolor = "red", edgewidth = 3, showleaflabel = false,
        )
        image = Makie.RGBAf.(_render_colorbuffer(figure))
        geometry = plot_object[:phylogeny_geometry][]
        path = only(geometry.minor_edge_paths)
        @test path.startpoint[2] == path.endpoint[2]
        anchor = PhyloMakie.edge_path_anchor(path)
        @test anchor[2] < 0
        @test minimum(Makie.data_limits(plot_object))[2] <= anchor[2]
        minor_id = edge_id(only(filter(e -> !is_major(e), collect(edges(phylogeny)))))
        edge_table = edge_positions(plot_object)
        row = findfirst(==(minor_id), edge_table.number)
        @test Point2f(edge_table.x[row], edge_table.y[row]) == anchor
        # Locate the unique red edge in the actual Cairo image. Its lowest
        # pixels must reach the curved anchor, well below the straight chord.
        red_pixels = findall(pixel -> pixel.r > 0.7 && pixel.g < 0.3 && pixel.b < 0.3, image)
        @test length(red_pixels) > 50
        curve_rows = extrema(index[1] for index in red_pixels)
        Makie.update!(plot_object; curved = :none)
        straight_image = Makie.RGBAf.(_render_colorbuffer(figure))
        straight_pixels = findall(pixel -> pixel.r > 0.7 && pixel.g < 0.3 && pixel.b < 0.3, straight_image)
        straight_rows = extrema(index[1] for index in straight_pixels)
        @test curve_rows[2] - straight_rows[2] > 50
    end
end
