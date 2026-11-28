defmodule BenchWeb.RunLive do
  @moduledoc "One run, updated over PubSub while attempts finish."

  use BenchWeb, :live_view

  alias BenchCore.Runs
  alias BenchWeb.Responsive

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    if connected?(socket), do: Phoenix.PubSub.subscribe(BenchCore.PubSub, "runs:#{id}")
    {:ok, assign(socket, :run, Runs.get_run!(id))}
  end

  @impl true
  def handle_info({:attempt, _id, _status}, socket) do
    {:noreply, assign(socket, :run, Runs.get_run!(socket.assigns.run.id))}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <.header>
        <span class="break-words">{@run.name || @run.model}</span>
        <:subtitle>
          <span class="break-all">{@run.model}</span>
          · {@run.harness} ·
          <span class="inline-flex items-center gap-2">
            <i :if={@run.status == "running"} class="ping" aria-hidden="true"></i>
            {@run.status}
          </span>
        </:subtitle>
        <:actions>
          <.link navigate={~p"/runs"} class="btn min-h-11 w-full sm:w-auto">All runs</.link>
        </:actions>
      </.header>

      <.live_component
        module={BenchWeb.CopyPromptLive}
        id="copy-prompt"
        title="Copy a prompt for this run"
        blurb="Starts from this run's harness, model, and tasks. Change them if you want a different attempt."
        harness={@run.harness}
        model={@run.model}
        tasks={@run.tasks}
      />

      <section :if={@run.hardware_profile} id="hardware" class="min-w-0">
        <h2 class="mb-2 font-semibold">Hardware</h2>
        <dl class="grid grid-cols-1 gap-3 sm:grid-cols-2">
          <div :for={{label, value} <- hardware_fields(@run.hardware_profile)} class="min-w-0">
            <dt class="text-xs font-medium uppercase tracking-wide text-base-content/60">{label}</dt>
            <dd class="break-words text-sm">{value}</dd>
          </div>
        </dl>
      </section>

      <Responsive.data_table id="attempts" rows={@run.attempts} row_id={fn attempt -> "attempt-#{attempt.id}" end}>
        <:col :let={attempt} label="Task">
          <.link navigate={~p"/attempts/#{attempt.id}"} class="link inline-flex min-h-11 items-center break-all">
            {attempt.task_id}
          </.link>
        </:col>
        <:col :let={attempt} label="Status">{attempt.status}</:col>
        <:col :let={attempt} label="Score">{attempt.composite}</:col>
        <:col :let={attempt} label="Pass">{attempt.hidden_passed}/{attempt.hidden_total}</:col>
      </Responsive.data_table>
    </Layouts.app>
    """
  end

  defp hardware_fields(profile) do
    [
      {"Label", profile.label},
      {"GPU", profile.gpu_model || "—"},
      {"VRAM", vram(profile.gpu_vram_mb)},
      {"CPU", profile.cpu || "—"},
      {"Inference", profile.inference_server || "—"},
      {"Quantization", profile.quantization || "—"}
    ]
    |> Enum.map(fn {label, value} -> {label, value || "—"} end)
  end

  defp vram(nil), do: "—"
  defp vram(mb), do: "#{mb} MB"
end
