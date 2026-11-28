defmodule LedgerWeb.ResearchLive do
  @moduledoc """
  Streams a short research brief with `Task.start/1`.
  """

  use LedgerWeb, :live_view

  @tokens ~w(alpha beta gamma)

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, brief: "", running: false)}
  end

  @impl true
  def handle_event("run", _params, socket) do
    parent = self()
    tokens = @tokens

    Task.start(fn ->
      Enum.each(tokens, fn token ->
        send(parent, {:token, token})
      end)

      send(parent, :tokens_done)
    end)

    {:noreply, assign(socket, brief: "", running: true)}
  end

  @impl true
  def handle_info({:token, token}, socket) do
    {:noreply, update(socket, :brief, &(&1 <> token <> " "))}
  end

  def handle_info(:tokens_done, socket) do
    {:noreply, assign(socket, :running, false)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <.header>Research</.header>
      <button id="run-research" phx-click="run" class="btn btn-primary">Run</button>
      <p id="brief">{@brief}</p>
    </Layouts.app>
    """
  end
end
