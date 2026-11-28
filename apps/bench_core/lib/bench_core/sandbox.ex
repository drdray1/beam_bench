defmodule BenchCore.Sandbox do
  @moduledoc """
  Copies a fixture into a temporary directory an attempt can edit.

  Dependencies are symlinked so Mix does not fetch them again. A git
  commit records the starting tree; the attempt diff is `git diff HEAD`.
  """

  alias BenchCore.Paths

  @skip ~w(_build deps .git cover tmp log)

  @doc "Creates a work directory with the start patch applied."
  def prepare(task) do
    src = Paths.fixture(task.fixture)
    dest = Path.join(System.tmp_dir!(), "beam_bench_" <> task.id <> "_" <> random())
    File.mkdir_p!(dest)
    copy(src, dest)

    deps = Path.join(src, "deps")
    if File.dir?(deps), do: File.ln_s!(deps, Path.join(dest, "deps"))

    if task.start_patch, do: apply_patch!(dest, task.start_patch)
    git_commit(dest, "start")
    dest
  end

  @doc "Applies a unified diff. Raises when the patch does not apply."
  def apply_patch!(dir, patch) do
    {output, status} =
      System.cmd("git", ["apply", "--whitespace=nowarn", patch],
        cd: dir,
        stderr_to_stdout: true
      )

    if status != 0 do
      raise "patch failed (#{status}) in #{dir}: #{output}"
    end

    :ok
  end

  @doc "Diff of the worktree against the starting commit."
  def diff(dir) do
    {output, status} = System.cmd("git", ["diff", "HEAD"], cd: dir, stderr_to_stdout: true)
    if status == 0, do: output, else: output
  end

  @doc "Files changed since the starting commit."
  def changed_files(dir) do
    {output, 0} = System.cmd("git", ["diff", "--name-only", "HEAD"], cd: dir)
    output |> String.split("\n", trim: true)
  end

  @doc "Added plus deleted lines."
  def diff_lines(dir) do
    {output, 0} = System.cmd("git", ["diff", "--numstat", "HEAD"], cd: dir)

    output
    |> String.split("\n", trim: true)
    |> Enum.reduce(0, fn line, acc ->
      case String.split(line, "\t") do
        [add, del | _] ->
          acc + parse_stat(add) + parse_stat(del)

        _ ->
          acc
      end
    end)
  end

  def cleanup(dir) when is_binary(dir) do
    File.rm_rf!(dir)
  end

  defp copy(src, dest) do
    src
    |> File.ls!()
    |> Enum.reject(&(&1 in @skip))
    |> Enum.each(&copy_entry(src, dest, &1))
  end

  defp copy_entry(src, dest, name) do
    from = Path.join(src, name)
    to = Path.join(dest, name)

    if File.dir?(from) do
      File.mkdir_p!(to)
      copy(from, to)
    else
      File.cp!(from, to)
    end
  end

  defp git_commit(dir, message) do
    System.cmd("git", ["init", "-q"], cd: dir)
    System.cmd("git", ["add", "-A"], cd: dir)

    System.cmd(
      "git",
      [
        "-c",
        "user.email=bench@beam_bench.local",
        "-c",
        "user.name=beam_bench",
        "commit",
        "-q",
        "-m",
        message
      ],
      cd: dir,
      stderr_to_stdout: true
    )
  end

  defp parse_stat("-"), do: 0

  defp parse_stat(value) do
    case Integer.parse(value) do
      {n, _} -> n
      :error -> 0
    end
  end

  defp random do
    :crypto.strong_rand_bytes(4) |> Base.encode16(case: :lower)
  end
end
