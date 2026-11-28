defmodule BenchWeb.CopyPromptLive do
  @moduledoc """
  Prominent control that copies a tailored agent prompt.
  """

  use BenchWeb, :live_component

  alias BenchWeb.AgentPrompt

  @impl true
  def update(assigns, socket) do
    socket =
      socket
      |> assign(id: assigns.id)
      |> assign_new(:title, fn -> assigns[:title] || "Copy agent prompt" end)
      |> assign_new(:blurb, fn ->
        assigns[:blurb] ||
          "A complete brief for Claude Code, OpenCode, Cursor, or any other agent."
      end)
      |> assign_new(:harness, fn -> assigns[:harness] || "minimal_loop" end)
      |> assign_new(:model, fn -> assigns[:model] || "mock" end)
      |> assign_new(:mode, fn -> to_string(assigns[:mode] || "local") end)
      |> assign_new(:preset_tasks, fn -> assigns[:tasks] || [] end)
      |> assign_new(:task_choice, fn ->
        if assigns[:tasks] in [nil, []], do: "all", else: "preset"
      end)
      |> assign_new(:open, fn -> false end)
      |> assign_new(:copied, fn -> false end)

    {:ok, assign(socket, :prompt, render_prompt(socket))}
  end

  @impl true
  def handle_event("change", params, socket) do
    socket =
      socket
      |> assign(:harness, params["harness"])
      |> assign(:model, blank(params["model"], "mock"))
      |> assign(:mode, params["mode"] || "local")
      |> assign(:task_choice, params["task_choice"] || "all")
      |> assign(:copied, false)

    {:noreply, assign(socket, :prompt, render_prompt(socket))}
  end

  def handle_event("toggle", _params, socket) do
    {:noreply, update(socket, :open, &(!&1))}
  end

  def handle_event("copied", _params, socket) do
    {:noreply, assign(socket, :copied, true)}
  end

  @impl true
  def render(assigns) do
    assigns = assign(assigns, :harnesses, AgentPrompt.harnesses())
    assigns = assign(assigns, :task_ids, AgentPrompt.task_ids())

    ~H"""
    <section id={@id} class="copy-prompt min-w-0 rounded-box border border-primary/40 bg-base-200 p-4">
      <h2 class="text-lg font-semibold">{@title}</h2>
      <p class="mt-1 text-sm text-base-content/70">{@blurb}</p>

      <form id={"#{@id}-form"} phx-change="change" phx-target={@myself} class="copy-fields mt-4 grid grid-cols-1 gap-3 sm:grid-cols-2">
        <label class="copy-field flex min-w-0 flex-col gap-1 text-sm">
          Harness
          <select name="harness" class="select min-h-11 w-full">
            <option :for={name <- @harnesses} value={name} selected={name == @harness}>{name}</option>
          </select>
        </label>
        <label class="copy-field flex min-w-0 flex-col gap-1 text-sm">
          Model
          <input type="text" name="model" value={@model} class="input min-h-11 w-full" />
        </label>
        <label class="copy-field flex min-w-0 flex-col gap-1 text-sm">
          Where it runs
          <select name="mode" class="select min-h-11 w-full">
            <option value="local" selected={@mode == "local"}>This machine</option>
            <option value="remote" selected={@mode == "remote"}>Remote worker</option>
          </select>
        </label>
        <label class="copy-field flex min-w-0 flex-col gap-1 text-sm">
          Tasks
          <select name="task_choice" class="select min-h-11 w-full">
            <option value="all" selected={@task_choice == "all"}>All tasks</option>
            <option :if={@preset_tasks != []} value="preset" selected={@task_choice == "preset"}>
              This run's tasks
            </option>
            <option :for={id <- @task_ids} value={id} selected={@task_choice == id}>{id}</option>
          </select>
        </label>
      </form>

      <div class="mt-4 flex flex-col gap-2 sm:flex-row">
        <button
          id={"#{@id}-copy"}
          type="button"
          phx-click="copied"
          phx-hook="CopyPrompt"
          phx-target={@myself}
          data-target={"#{@id}-source"}
          class="btn btn-primary min-h-11 w-full sm:w-auto"
        >
          <.icon name={if(@copied, do: "hero-check", else: "hero-clipboard-document")} class="size-5" />
          {if @copied, do: "Copied!", else: "Copy agent prompt"}
          <span class="arr" aria-hidden="true">→</span>
        </button>
        <button
          type="button"
          phx-click="toggle"
          phx-target={@myself}
          class="btn btn-ghost min-h-11 w-full sm:w-auto"
        >
          {if @open, do: "Hide prompt", else: "Preview prompt"}
        </button>
      </div>

      <p
        :if={@copied}
        id={"#{@id}-toast"}
        role="status"
        class="mt-3 rounded-box bg-success/20 px-3 py-2 text-sm"
      >
        Copied! Paste it into the agent.
      </p>

      <textarea
        id={"#{@id}-source"}
        readonly
        class={[
          "mt-3 w-full max-w-full whitespace-pre-wrap break-words rounded bg-base-100 p-3 font-mono text-xs",
          !@open && "sr-only"
        ]}
      >{@prompt}</textarea>
    </section>
    """
  end

  defp render_prompt(socket) do
    AgentPrompt.build(
      harness: socket.assigns.harness,
      model: socket.assigns.model,
      mode: socket.assigns.mode,
      tasks: chosen_tasks(socket)
    )
  end

  defp chosen_tasks(socket) do
    case socket.assigns.task_choice do
      "all" -> []
      "preset" -> socket.assigns.preset_tasks
      id -> [id]
    end
  end

  defp blank(nil, fallback), do: fallback
  defp blank("", fallback), do: fallback
  defp blank(value, _fallback), do: value
end
