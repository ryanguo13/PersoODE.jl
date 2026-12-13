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
        canonical = "https://ryanguo13.github.io/PersoODE.jl",
        edit_link = "main",
        assets = String[],
    ),
    pages = [
        "Home" => "index.md",
        "Quickstart & Variants" => "quickstart.md",
        "Theory & Formal Proofs" => "theory.md",
        "Benchmarks" => "benchmarks.md",
        "Public API" => "api.md",
        "Internal Architecture & API" => "internals.md",
    ],
)

deploydocs(
    repo = "github.com/ryanguo13/PersoODE.jl.git",
    devbranch = "main",
)
