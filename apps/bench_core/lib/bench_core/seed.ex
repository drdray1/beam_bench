defmodule BenchCore.Seed do
  @moduledoc """
  Example runs for the dashboard. Numbers are illustrative, not measurements.
  """

  alias BenchCore.Attempt
  alias BenchCore.HardwareProfile
  alias BenchCore.Repo
  alias BenchCore.Run

  @tasks ~w(
    t01_add_cuisine t02_live_validation t03_streams t04_filter_params
    t05_function_component t06_scope_bug t07_liveview_test
    t08_meal_plans t09_uploads t10_pubsub t11_oban t12_assign_async
    t13_start_async t14_sortable t15_rate_limit t16_hmac t17_csv
    t18_presence t19_message_cache t20_roles t21_tenant_scope
    t22_market_client t23_infinite_scroll t24_warnings t25_pubsub_race
    t26_split_studio t27_coverage
  )

  def insert! do
    profiles = [
      profile!("rtx-3070-8gb", "NVIDIA GeForce RTX 3070", 8192, "llama.cpp", "Q4_K_M"),
      profile!("rtx-4090-24gb", "NVIDIA GeForce RTX 4090", 24_576, "vLLM", "fp8"),
      profile!("api", nil, nil, "anthropic", nil)
    ]

    rows = [
      {"claude-sonnet", "claude_code", "api", 0.86, 0.04, 42.0, 180_000},
      {"claude-opus", "claude_code", "api", 0.93, 0.11, 28.0, 240_000},
      {"qwen2.5-coder-7b", "openai_compatible", "rtx-3070-8gb", 0.41, 0.0, 48.0, 90_000},
      {"qwen2.5-coder-14b", "openai_compatible", "rtx-4090-24gb", 0.62, 0.0, 71.0, 110_000},
      {"qwen2.5-coder-7b", "minimal_loop", "rtx-3070-8gb", 0.33, 0.0, 55.0, 70_000}
    ]

    Enum.each(rows, fn {model, harness, hardware, pass, cost, tps, wall} ->
      profile = Enum.find(profiles, &(&1.label == hardware))

      {:ok, run} =
        %Run{}
        |> Run.changeset(%{
          name: "#{model} · #{harness} · #{hardware}",
          status: "completed",
          model: model,
          harness: harness,
          executor: "local",
          seed: 1,
          temperature: 0.0,
          k: 1,
          tasks: @tasks,
          hardware_profile_id: profile.id
        })
        |> Repo.insert()

      Enum.with_index(@tasks, 1)
      |> Enum.each(fn {task_id, index} ->
        rate = pass_for(pass, index)
        composite = Float.round(rate * 0.95, 4)

        %Attempt{}
        |> Attempt.changeset(%{
          run_id: run.id,
          task_id: task_id,
          status: "completed",
          k_index: 1,
          gates: %{"compile" => true, "visible_tests" => rate > 0.2},
          hidden_passed: round(rate * 4),
          hidden_total: 4,
          pass_rate: rate,
          quality: %{"format_ok" => true, "out_of_scope" => 0},
          efficiency: %{"cost_usd" => cost, "tokens_per_sec" => tps, "wall_ms" => wall},
          composite: composite,
          cost_usd: cost,
          wall_ms: wall,
          tokens_per_sec: tps,
          input_tokens: 12_000 + index * 100,
          output_tokens: 1_800 + index * 20
        })
        |> Repo.insert!()
      end)
    end)

    :ok
  end

  defp profile!(label, gpu, vram, server, quant) do
    %HardwareProfile{}
    |> HardwareProfile.changeset(%{
      label: label,
      gpu_model: gpu,
      gpu_vram_mb: vram,
      cpu: "seed",
      ram_mb: 32_768,
      os: "Linux",
      inference_server: server,
      quantization: quant,
      gen_tokens_per_sec: 40.0
    })
    |> Repo.insert!()
  end

  defp pass_for(base, index) do
    wobble = rem(index * 17, 20) / 100
    min(1.0, max(0.0, base - 0.08 + wobble))
  end
end
