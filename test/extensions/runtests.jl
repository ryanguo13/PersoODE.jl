using Test

@testset "PersoODE extensions" begin
    include("sparse_ad.jl")
    include("catalyst.jl")
    include("sciml.jl")
    include("combined.jl")
end
