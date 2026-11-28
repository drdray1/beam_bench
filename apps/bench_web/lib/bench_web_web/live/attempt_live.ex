defmodule BenchWeb.AttemptLive do
  @moduledoc "Diff and normalized trace for one attempt."

  use BenchWeb, :live_view

  alias BenchCore.Attempt
  alias BenchCore.Repo

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    attempt =
      Attempt
      |> Repo.get!(id)
      |> Repo.preload([:trace_events, run: :hardware_profile])

    {:ok, assign(socket, :attempt, attempt)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <.header>
        <span class="break-all">{@attempt.task_id}</span>
        <:subtitle>
          <span class="break-all">{@attempt.run.model}</span>
          · {@attempt.run.harness} · score {@attempt.composite}
          <span :if={@attempt.run.hardware_profile}>
            · {@attempt.run.hardware_profile.label}
          </span>
        </:subtitle>
        <:actions>
          <.link navigate={~p"/runs/#{@attempt.run_id}"} class="btn min-h-11 w-full sm:w-auto">
            Back to run
          </.link>
        </:actions>
      </.header>

      <section id="diff" class="min-w-0 space-y-2">
        <h2 class="font-semibold">Diff</h2>
        <pre class="max-w-full overflow-x-auto whitespace-pre-wrap break-words rounded bg-base-200 p-3 text-xs"><code>{@attempt.diff || "(no diff)"}</code></pre>
      </section>

      <section id="trace" class="min-w-0 space-y-2">
        <h2 class="font-semibold">Trace</h2>
        <ol class="space-y-2">
          <li
            :for={event <- @attempt.trace_events}
            id={"trace-#{event.id}"}
            class="min-w-0 rounded bg-base-200 p-3 text-sm"
          >
            <span class="break-all font-mono">{event.seq}. {event.kind}</span>
            <pre class="mt-1 max-w-full overflow-x-auto whitespace-pre-wrap break-words text-xs">{inspect(event.payload)}</pre>
          </li>
        </ol>
      </section>
    </Layouts.app>
    """
  end
end
