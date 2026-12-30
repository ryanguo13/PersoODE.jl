using Test

@testset "PersoODE extensions" begin
    include("sparse_ad.jl")
    include("catalyst.jl")
    include("sciml.jl")
    include("sciml_callbacks.jl")
    include("sciml_interpolation.jl")
    include("combined.jl")
end
