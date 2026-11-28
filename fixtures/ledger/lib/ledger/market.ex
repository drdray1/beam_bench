defmodule Ledger.Market do
  @moduledoc """
  Behaviour for quote providers. The watchlist calls `quotes/1` on the
  configured client.
  """

  @callback quotes([String.t()]) ::
              {:ok, [%{symbol: String.t(), price: String.t()}]} | {:error, term()}

  @doc """
  The configured market client, defaulting to the stub.
  """
  def client do
    Application.get_env(:ledger, :market_client, Ledger.Market.Stub)
  end

  @doc """
  Fetches quotes for `symbols` from the configured client.
  """
  def quotes(symbols) when is_list(symbols) do
    client().quotes(symbols)
  end
end
