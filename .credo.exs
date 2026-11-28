%{
  configs: [
    %{
      name: "default",
      files: %{
        included: ["apps/*/lib/**/*.{ex,exs}", "apps/*/test/**/*.{ex,exs}"],
        excluded: [
          ~r"/_build/",
          ~r"/deps/",
          ~r"/apps/bench_web/lib/bench_web_web/components/core_components.ex",
          ~r"/apps/bench_web/lib/bench_web_web/components/layouts.ex"
        ]
      },
      strict: true,
      color: false,
      checks: %{
        disabled: [
          {Credo.Check.Readability.ModuleDoc, []}
        ]
      }
    }
  ]
}
