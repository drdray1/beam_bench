defmodule BenchWeb.HardwareLive do
  @moduledoc "Machines that have been recorded on a run."

  use BenchWeb, :live_view

  alias BenchCore.Runs
  alias BenchWeb.Responsive

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, :profiles, Runs.list_hardware())}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <.header>
        Hardware
        <:subtitle>GPUs and hosts attached to runs.</:subtitle>
      </.header>

      <Responsive.data_table
        id="hardware-profiles"
        rows={@profiles}
        row_id={fn profile -> "hardware-#{profile.id}" end}
        empty="No hardware profiles yet."
      >
        <:col :let={profile} label="Label">{profile.label}</:col>
        <:col :let={profile} label="GPU">{profile.gpu_model || "—"}</:col>
        <:col :let={profile} label="VRAM">{vram(profile)}</:col>
        <:col :let={profile} label="CPU">{profile.cpu || "—"}</:col>
        <:col :let={profile} label="Inference">{profile.inference_server || "—"}</:col>
      </Responsive.data_table>
    </Layouts.app>
    """
  end

  defp vram(%{gpu_vram_mb: nil}), do: "—"
  defp vram(%{gpu_vram_mb: mb}), do: "#{mb} MB"
end
