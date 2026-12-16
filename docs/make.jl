using Documenter, PersoODE, CommonSolve

DocMeta.setdocmeta!(
    PersoODE,
    :DocTestSetup,
    :(using PersoODE, SparseArrays, LinearAlgebra);
    recursive = true,
)

makedocs(
    sitename = "PersoODE.jl",
    modules = [PersoODE],
    authors = "Ryan Kwok and contributors",
    checkdocs = :all,
    warnonly = false,
    format = Documenter.HTML(
        prettyurls = get(ENV, "CI", "false") == "true",
        canonical = "https://ryanguo13.github.io/PersoODE.jl/dev/",
        edit_link = "main",
        assets = String[],
    ),
    pages = [
        "Home" => "index.md",
        "Quickstart & Variants" => "quickstart.md",
        "Automatic sparse Jacobians" => "sparse_ad.md",
        "Catalyst and SBML" => "catalyst.md",
        "Events and SciML" => "events.md",
        "Theory & Formal Proofs" => "theory.md",
        "Benchmarks" => "benchmarks.md",
        "Public API" => "api.md",
        "Internal Architecture & API" => "internals.md",
    ],
)

# Build docs on every CI run, but publish only the development site from main.
if get(ENV, "GITHUB_REF", "") == "refs/heads/main"
    deploydocs(
        repo = "github.com/ryanguo13/PersoODE.jl.git",
        devbranch = "main",
        versions = ["dev" => "dev"],
    )
end
