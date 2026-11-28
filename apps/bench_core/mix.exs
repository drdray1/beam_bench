defmodule BenchCore.MixProject do
  use Mix.Project

  def project do
    [
      app: :bench_core,
      version: "0.1.0",
      build_path: "../../_build",
      config_path: "../../config/config.exs",
      deps_path: "../../deps",
      lockfile: "../../mix.lock",
      elixir: "~> 1.17",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps()
    ]
  end

  def application do
    [
      mod: {BenchCore.Application, []},
      extra_applications: [:logger, :runtime_tools, :crypto, :inets]
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp deps do
    [
      {:ecto_sql, "~> 3.13"},
      {:postgrex, ">= 0.0.0"},
      {:oban, "~> 2.19"},
      {:jason, "~> 1.4"},
      {:yaml_elixir, "~> 2.11"},
      {:phoenix_pubsub, "~> 2.1"},
      {:req, "~> 0.5"},
      {:bench_harness, in_umbrella: true}
    ]
  end
end
