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
        {@attempt.task_id}
        <:subtitle>
          {@attempt.run.model} · {@attempt.run.harness} · score {@attempt.composite}
        </:subtitle>
        <:actions>
          <.link navigate={~p"/runs/#{@attempt.run_id}"} class="btn">Back to run</.link>
        </:actions>
      </.header>

      <section id="diff" class="space-y-2">
        <h2 class="font-semibold">Diff</h2>
        <pre class="overflow-x-auto rounded bg-base-200 p-3 text-xs"><code>{@attempt.diff || "(no diff)"}</code></pre>
      </section>

      <section id="trace" class="space-y-2">
        <h2 class="font-semibold">Trace</h2>
        <ol class="space-y-2">
          <li :for={event <- @attempt.trace_events} id={"trace-#{event.id}"} class="rounded bg-base-200 p-3 text-sm">
            <span class="font-mono">{event.seq}. {event.kind}</span>
            <pre class="mt-1 overflow-x-auto text-xs">{inspect(event.payload)}</pre>
          </li>
        </ol>
      </section>
    </Layouts.app>
    """
  end
end
