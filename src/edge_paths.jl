const EDGE_PATH_ALIGNMENT_RTOL = 1.0e-10

"""Data-space edge geometry shared by strokes, annotation anchors, and arrows."""
struct EdgePath
    startpoint::Makie.Point2d
    endpoint::Makie.Point2d
    controlpoint::Union{Nothing, Makie.Point2d}
    points::Vector{Makie.Point2f}
    bounds::Makie.Rect2d
end

function EdgePath(
        startpoint::Makie.Point2d,
        endpoint::Makie.Point2d,
        controlpoint::Union{Nothing, Makie.Point2d} = nothing,
    )::EdgePath
    if isnothing(controlpoint)
        lower = min.(startpoint, endpoint)
        upper = max.(startpoint, endpoint)
        return EdgePath(
            startpoint, endpoint, nothing,
            Makie.Point2f[startpoint, endpoint],
            Makie.Rect2d(lower, upper - lower),
        )
    end

    # Represent the quadratic exactly using Makie's cubic path command. Makie
    # supplies both subdivision for line rendering and bounds at curve extrema.
    first_control = startpoint + (2 / 3) * (controlpoint - startpoint)
    second_control = endpoint + (2 / 3) * (controlpoint - endpoint)
    path = Makie.BezierPath(
        [
            Makie.MoveTo(startpoint),
            Makie.CurveTo(first_control, second_control, endpoint),
        ]
    )
    points = Makie.convert_arguments(Makie.PointBased(), path)[1]
    return EdgePath(startpoint, endpoint, controlpoint, Makie.Point2f.(points), path.boundingbox)
end

function hybrid_edge_path(
        startpoint::Makie.Point2d,
        endpoint::Makie.Point2d,
        curved::Bool,
        bend::Real,
    )::EdgePath
    curved || return EdgePath(startpoint, endpoint)
    x0, y0 = startpoint
    x2, y2 = endpoint
    dx, dy = abs(x2 - x0), abs(y2 - y0)
    if dx == dy == 0 || dx <= EDGE_PATH_ALIGNMENT_RTOL * dy
        return EdgePath(startpoint, endpoint)
    elseif dy <= EDGE_PATH_ALIGNMENT_RTOL * dx
        bend == 0 && return EdgePath(startpoint, endpoint)
        return EdgePath(startpoint, endpoint, Makie.Point2d((x0 + x2) / 2, y2 - bend))
    end
    controlpoint = x0 > x2 ? Makie.Point2d(x2, y0) : Makie.Point2d(x0, y2)
    return EdgePath(startpoint, endpoint, controlpoint)
end

function edge_path_anchor(path::EdgePath)::Makie.Point2f
    startpoint, endpoint, controlpoint = path.startpoint, path.endpoint, path.controlpoint
    isnothing(controlpoint) && return Makie.Point2f((startpoint + endpoint) / 2)
    # Preserve horizontal centering of edge annotations, rather than choosing
    # the halfway parameter or the halfway arc length of an asymmetric curve.
    t = if controlpoint[1] == startpoint[1]
        sqrt(0.5)
    elseif controlpoint[1] == endpoint[1]
        1 - sqrt(0.5)
    else
        0.5
    end
    return Makie.Point2f(
        (1 - t)^2 * startpoint + 2 * (1 - t) * t * controlpoint + t^2 * endpoint,
    )
end
