defmodule Ledger.Market.Stub do
  @moduledoc """
  Deterministic quotes for local development and tests.

  The symbol `BROKEN` returns an error so failure states can be exercised.
  """

  @behaviour Ledger.Market

  @impl true
  def quotes(symbols) when is_list(symbols) do
    if "BROKEN" in symbols do
      {:error, :unavailable}
    else
      {:ok, Enum.map(symbols, &quote_symbol/1)}
    end
  end

  defp quote_symbol(symbol) do
    %{symbol: symbol, price: price(symbol)}
  end

  defp price("AAPL"), do: "188.00"
  defp price("MSFT"), do: "420.00"
  defp price(_symbol), do: "10.00"
end
