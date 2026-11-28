defmodule BenchCore.Checks do
  @moduledoc """
  Grades a fixture worktree: gates, hidden tests, coverage, and mutations.
  """

  defstruct compile_ok: false,
            visible_ok: false,
            hidden_ok: false,
            hidden_passed: 0,
            hidden_total: 0,
            format_ok: true,
            coverage: %{},
            mutations: [],
            commands: [],
            log: ""

  @doc "Runs the checks configured for `task`."
  def grade(dir, task, opts \\ []) do
    log = []
    compile = if Keyword.get(opts, :compile, true), do: compile(dir), else: {true, ""}
    visible = if Keyword.get(opts, :visible, false), do: visible_tests(dir), else: {true, ""}
    format = if Keyword.get(opts, :format, false), do: format_check(dir), else: {true, ""}
    coverage = coverage(dir, task)
    mutations = mutations(dir, task)
    copy_hidden(task, dir)
    hidden = hidden_tests(dir, task)
    commands = commands(dir, task)

    %__MODULE__{
      compile_ok: elem(compile, 0),
      visible_ok: elem(visible, 0),
      hidden_ok: hidden.ok,
      hidden_passed: hidden.passed,
      hidden_total: hidden.total,
      format_ok: elem(format, 0),
      coverage: coverage,
      mutations: mutations,
      commands: commands,
      log:
        Enum.join([elem(compile, 1), elem(visible, 1), elem(format, 1), hidden.log | log], "\n")
    }
  end

  @doc "True when a starting tree fails the hidden contract."
  def failing?(task, %__MODULE__{} = grade) do
    not passing?(task, grade)
  end

  @doc "True when every configured check passes."
  def passing?(task, %__MODULE__{} = grade) do
    hidden_required = get_in(task.checks, ["hidden", "required"]) != false
    hidden_ok = not hidden_required or (grade.hidden_ok and grade.hidden_total > 0)
    commands_ok = Enum.all?(grade.commands, & &1.ok)
    coverage_ok = coverage_ok?(task, grade.coverage)
    mutations_ok = mutations_ok?(task, grade.mutations)

    hidden_ok and commands_ok and coverage_ok and mutations_ok
  end

  def out_of_scope(_changed, allowed) when allowed in [nil, []], do: []

  def out_of_scope(changed, allowed) do
    Enum.reject(changed, fn file ->
      Enum.any?(allowed, fn path ->
        file == path or String.starts_with?(file, path <> "/")
      end)
    end)
  end

  defp compile(dir) do
    mix(dir, ["compile", "--warnings-as-errors", "--force"])
  end

  defp visible_tests(dir) do
    mix(dir, ["test", "--exclude", "hidden", "--seed", "0"])
  end

  defp format_check(dir) do
    mix(dir, ["format", "--check-formatted"])
  end

  defp hidden_tests(dir, task) do
    path = Path.join(dir, "test/hidden")

    if File.dir?(path) and Path.wildcard(Path.join(path, "**/*.exs")) != [] do
      {ok, output} = mix(dir, ["test", "test/hidden", "--seed", "0"])
      {passed, total} = parse_exunit(output)

      %{
        ok: ok and passed == total and total > 0,
        passed: passed,
        total: max(total, if(ok, do: 1, else: 0)),
        log: output
      }
    else
      required = get_in(task.checks, ["hidden", "required"]) != false
      %{ok: not required, passed: 0, total: 0, log: ""}
    end
  end

  defp commands(dir, task) do
    task.checks
    |> Map.get("commands", [])
    |> Enum.map(fn command ->
      args = Map.fetch!(command, "mix")
      {ok, output} = mix(dir, args)
      %{name: Map.get(command, "name", Enum.join(args, " ")), ok: ok, log: output}
    end)
  end

  defp coverage(dir, task) do
    case get_in(task.checks, ["coverage", "minimum"]) do
      nil ->
        %{}

      _minimum ->
        {_ok, output} = mix(dir, ["test", "--cover", "--seed", "0"])
        parse_coverage(output)
    end
  end

  defp coverage_ok?(task, found) do
    case task.checks["coverage"] do
      nil ->
        true

      %{"minimum" => minimum, "modules" => modules} ->
        Enum.all?(modules, fn module ->
          Map.get(found, module, 0.0) + 0.0001 >= minimum
        end)
    end
  end

  defp mutations(dir, task) do
    case task.checks["mutations"] do
      nil ->
        []

      spec ->
        test_file = Map.fetch!(spec, "test_file")
        apply_mutations(dir, test_file, spec["mutations"] || [])
    end
  end

  defp apply_mutations(dir, test_file, mutations) do
    full = Path.join(dir, test_file)

    if File.exists?(full) do
      Enum.map(mutations, &kill_mutation(dir, test_file, &1))
    else
      [%{id: "missing_test_file", killed: false}]
    end
  end

  defp mutations_ok?(task, results) do
    case task.checks["mutations"] do
      nil -> true
      _ -> results != [] and Enum.all?(results, & &1.killed)
    end
  end

  defp kill_mutation(dir, test_file, mutation) do
    path = Path.join(dir, mutation["path"])
    original = File.read!(path)
    mutated = String.replace(original, mutation["from"], mutation["to"], global: false)

    if mutated == original do
      %{id: mutation["id"], killed: false}
    else
      File.write!(path, mutated)
      {ok, _output} = mix(dir, ["test", test_file, "--seed", "0"])
      File.write!(path, original)
      %{id: mutation["id"], killed: not ok}
    end
  end

  defp copy_hidden(task, dir) do
    src = Path.join(task.dir, "hidden_tests")
    dest = Path.join(dir, "test/hidden")

    if File.dir?(src) do
      File.mkdir_p!(dest)

      src
      |> then(fn root ->
        Path.wildcard(Path.join(root, "**/*.exs")) ++ Path.wildcard(Path.join(root, "**/*.ex"))
      end)
      |> Enum.each(fn file ->
        rel = Path.relative_to(file, src)
        target = Path.join(dest, rel)
        File.mkdir_p!(Path.dirname(target))
        File.cp!(file, target)
      end)
    end
  end

  defp mix(dir, args) do
    {output, status} =
      System.cmd("mix", args,
        cd: dir,
        stderr_to_stdout: true,
        env: [{"MIX_ENV", "test"}]
      )

    {status == 0, output}
  end

  defp parse_exunit(output) do
    plain = String.replace(output, ~r/\e\[[0-9;]*m/, "")

    cond do
      Regex.run(~r/Result: (\d+)\/(\d+) passed/, plain) ->
        [_, passed, total] = Regex.run(~r/Result: (\d+)\/(\d+) passed/, plain)
        {String.to_integer(passed), String.to_integer(total)}

      Regex.run(~r/Result: (\d+) passed/, plain) ->
        [_, n] = Regex.run(~r/Result: (\d+) passed/, plain)
        {String.to_integer(n), String.to_integer(n)}

      Regex.run(~r/(\d+) tests?, 0 failures/, plain) ->
        [_, n] = Regex.run(~r/(\d+) tests?, 0 failures/, plain)
        {String.to_integer(n), String.to_integer(n)}

      Regex.run(~r/(\d+) tests?, (\d+) failures?/, plain) ->
        [_, total, failed] = Regex.run(~r/(\d+) tests?, (\d+) failures?/, plain)
        total = String.to_integer(total)
        failed = String.to_integer(failed)
        {total - failed, total}

      true ->
        {0, 0}
    end
  end

  defp parse_coverage(output) do
    plain = String.replace(output, ~r/\e\[[0-9;]*m/, "")

    Regex.scan(
      ~r/^\s*\|?\s*([\d.]+)%\s+\|\s+([A-Z][\w.]+)\s*\|?\s*$/m,
      plain
    )
    |> Map.new(fn [_, percent, module] -> {module, String.to_float(percent)} end)
  end
end
