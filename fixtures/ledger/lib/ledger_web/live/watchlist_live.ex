defmodule LedgerWeb.WatchlistLive do
  @moduledoc """
  Watchlist with prices loaded in `mount`.
  """

  use LedgerWeb, :live_view

  alias Ledger.Market
  alias Ledger.Watchlist

  @impl true
  def mount(_params, _session, socket) do
    items = Watchlist.list_items(socket.assigns.current_scope)

    {:ok,
     socket
     |> assign(:items, items)
     |> assign(:prices, load_prices(items))
     |> assign(:form, to_form(%{"symbol" => ""}, as: :item))}
  end

  @impl true
  def handle_event("save", %{"item" => params}, socket) do
    case Watchlist.add_item(socket.assigns.current_scope, params) do
      {:ok, _item} ->
        items = Watchlist.list_items(socket.assigns.current_scope)

        {:noreply,
         socket
         |> assign(:items, items)
         |> assign(:prices, load_prices(items))
         |> assign(:form, to_form(%{"symbol" => ""}, as: :item))}

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  @impl true
  def handle_event("delete", %{"id" => id}, socket) do
    _ = Watchlist.delete_item(socket.assigns.current_scope, id)
    items = Watchlist.list_items(socket.assigns.current_scope)

    {:noreply,
     socket
     |> assign(:items, items)
     |> assign(:prices, load_prices(items))}
  end

  defp load_prices(items) do
    symbols = Enum.map(items, & &1.symbol)

    case Market.quotes(symbols) do
      {:ok, quotes} -> Map.new(quotes, &{&1.symbol, &1.price})
      {:error, _reason} -> :error
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <.header>
        Watchlist
        <:subtitle>Signed in as {@current_scope.user.email}</:subtitle>
      </.header>

      <.form for={@form} id="item-form" phx-submit="save">
        <.input field={@form[:symbol]} type="text" label="Symbol" />
        <.button>Add symbol</.button>
      </.form>

      <p :if={@prices == :error} id="quotes-error">Quotes could not be loaded.</p>

      <ul id="positions" class="space-y-2">
        <li :for={item <- @items} id={"position-#{item.id}"} data-position={item.position}>
          <span class="font-medium">{item.symbol}</span>
          <span :if={is_map(@prices)} id={"price-#{item.symbol}"}>{@prices[item.symbol]}</span>
          <button
            phx-click="delete"
            phx-value-id={item.id}
            id={"delete-#{item.id}"}
            class="btn btn-xs"
          >
            Remove
          </button>
        </li>
      </ul>
    </Layouts.app>
    """
  end
end
