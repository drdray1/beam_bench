defmodule BenchHarness.Adapters.MinimalLoop do
  @moduledoc """
  A small tool loop used as the control harness.

  Tools are `list_files`, `read_file`, `write_file`, and `run_mix`. When
  the model name is `mock`, or `BENCH_MOCK=1`, the loop replays a JSON
  recording instead of calling a server. Otherwise it speaks the OpenAI
  chat-completions tool protocol to `context.endpoint`.
  """

  alias BenchHarness.Adapters.OpenAICompatible

  @behaviour BenchHarness.Adapter

  @mix_allow ~w(compile test format credo)

  @impl true
  def prepare(_context), do: :ok

  @impl true
  def run(context) do
    if mock?(context) do
      replay(context)
    else
      OpenAICompatible.run(Map.put(context, :tools, tool_schema()))
    end
  end

  defp mock?(context) do
    context.model == "mock" or System.get_env("BENCH_MOCK") == "1"
  end

  defp replay(context) do
    path = recording_path(context.task_id)
    steps = path |> File.read!() |> Jason.decode!() |> Map.fetch!("steps")

    {trace, calls} =
      Enum.reduce(steps, {[], 0}, fn step, {trace, calls} ->
        apply_step(context.workdir, step, trace, calls)
      end)

    {:ok,
     %{
       trace: Enum.reverse(trace),
       usage: %{input_tokens: 0, output_tokens: 0, cost_usd: 0.0},
       turns: length(steps),
       tool_calls: calls
     }}
  end

  defp apply_step(workdir, %{"tool_calls" => calls}, trace, count) do
    Enum.reduce(calls, {trace, count}, fn call, {trace, count} ->
      args = call["arguments"]
      output = exec_tool(workdir, call["name"], args)

      event = %{
        "kind" => "tool_call",
        "name" => call["name"],
        "arguments" => args,
        "output" => output
      }

      {[event | trace], count + 1}
    end)
  end

  defp apply_step(_workdir, %{"content" => content}, trace, count) do
    {[%{"kind" => "message", "role" => "assistant", "content" => content} | trace], count}
  end

  @doc false
  def exec_tool(workdir, "list_files", %{"path" => path}) do
    dir = safe_join(workdir, path || ".")
    dir |> File.ls!() |> Enum.sort() |> Enum.join("\n")
  end

  def exec_tool(workdir, "read_file", %{"path" => path}) do
    File.read!(safe_join(workdir, path))
  end

  def exec_tool(workdir, "write_file", %{"path" => path, "content" => content}) do
    target = safe_join(workdir, path)
    File.mkdir_p!(Path.dirname(target))
    File.write!(target, content)
    "wrote #{path}"
  end

  def exec_tool(workdir, "run_mix", %{"args" => args}) when is_list(args) do
    command = List.first(args) || ""

    if command in @mix_allow do
      {output, status} = System.cmd("mix", args, cd: workdir, stderr_to_stdout: true)
      "exit #{status}\n" <> output
    else
      "refused mix #{command}"
    end
  end

  def exec_tool(_workdir, name, _args), do: "unknown tool #{name}"

  defp safe_join(root, path) do
    expanded = Path.expand(path, root)

    unless String.starts_with?(expanded, Path.expand(root)) do
      raise "path escapes the worktree: #{path}"
    end

    expanded
  end

  defp recording_path(task_id) do
    Path.join(:code.priv_dir(:bench_harness), "recordings/#{task_id}.json")
  end

  defp tool_schema do
    [
      %{"name" => "list_files", "parameters" => %{"path" => "string"}},
      %{"name" => "read_file", "parameters" => %{"path" => "string"}},
      %{"name" => "write_file", "parameters" => %{"path" => "string", "content" => "string"}},
      %{"name" => "run_mix", "parameters" => %{"args" => "array"}}
    ]
  end
end
