defmodule BenchCore.Hardware do
  @moduledoc """
  Captures the machine under test.

  GPU fields come from `nvidia-smi` when it is installed, otherwise from
  `BENCH_GPU_*` environment variables so a remote worker can label a 3070
  without parsing a driver that is not on PATH.
  """

  alias BenchCore.HardwareProfile
  alias BenchCore.Repo

  def capture(overrides \\ %{}) do
    gpu = gpu()

    %{
      label: overrides[:label] || System.get_env("BENCH_HARDWARE_LABEL") || default_label(gpu),
      gpu_model: overrides[:gpu_model] || gpu.model,
      gpu_vram_mb: overrides[:gpu_vram_mb] || gpu.vram_mb,
      gpu_driver: gpu.driver,
      cuda_version: gpu.cuda,
      cpu: cpu(),
      ram_mb: ram_mb(),
      os: os(),
      inference_server: System.get_env("BENCH_INFERENCE_SERVER"),
      inference_version: System.get_env("BENCH_INFERENCE_VERSION"),
      quantization: System.get_env("BENCH_QUANTIZATION"),
      context_length: env_int("BENCH_CONTEXT_LENGTH"),
      prompt_tokens_per_sec: env_float("BENCH_PROMPT_TPS"),
      gen_tokens_per_sec: env_float("BENCH_GEN_TPS"),
      ttft_ms: env_float("BENCH_TTFT_MS"),
      raw: %{"hostname" => hostname()}
    }
  end

  def persist(attrs) do
    %HardwareProfile{}
    |> HardwareProfile.changeset(attrs)
    |> Repo.insert()
  end

  defp gpu do
    case System.cmd(
           "nvidia-smi",
           ["--query-gpu=name,memory.total,driver_version", "--format=csv,noheader"],
           stderr_to_stdout: true
         ) do
      {line, 0} ->
        case String.split(line, ",", parts: 3) |> Enum.map(&String.trim/1) do
          [name, mem, driver] ->
            %{model: name, vram_mb: parse_mem(mem), driver: driver, cuda: cuda()}

          _ ->
            env_gpu()
        end

      _ ->
        env_gpu()
    end
  rescue
    ErlangError -> env_gpu()
  end

  defp env_gpu do
    %{
      model: System.get_env("BENCH_GPU_MODEL"),
      vram_mb: env_int("BENCH_GPU_VRAM_MB"),
      driver: System.get_env("BENCH_GPU_DRIVER"),
      cuda: System.get_env("BENCH_CUDA_VERSION")
    }
  end

  defp cuda do
    case System.cmd("nvidia-smi", ["--query-gpu=cuda_version", "--format=csv,noheader"],
           stderr_to_stdout: true
         ) do
      {line, 0} -> String.trim(line)
      _ -> System.get_env("BENCH_CUDA_VERSION")
    end
  rescue
    ErlangError -> nil
  end

  defp cpu do
    case File.read("/proc/cpuinfo") do
      {:ok, text} ->
        case Regex.run(~r/model name\s+:\s+(.+)/, text) do
          [_, name] -> String.trim(name)
          _ -> "unknown"
        end

      _ ->
        "unknown"
    end
  end

  defp ram_mb do
    case File.read("/proc/meminfo") do
      {:ok, text} ->
        case Regex.run(~r/MemTotal:\s+(\d+)/, text) do
          [_, kb] -> div(String.to_integer(kb), 1024)
          _ -> nil
        end

      _ ->
        nil
    end
  end

  defp os do
    {uname, 0} = System.cmd("uname", ["-sr"])
    String.trim(uname)
  end

  defp hostname do
    {:ok, name} = :inet.gethostname()
    to_string(name)
  end

  defp default_label(%{model: model}) when is_binary(model), do: model
  defp default_label(_), do: "cpu"

  defp parse_mem(text) do
    case Integer.parse(text) do
      {n, _} -> n
      :error -> nil
    end
  end

  defp env_int(name) do
    case System.get_env(name) do
      nil -> nil
      value -> String.to_integer(value)
    end
  end

  defp env_float(name) do
    case System.get_env(name) do
      nil -> nil
      value -> String.to_float(value)
    end
  end
end
