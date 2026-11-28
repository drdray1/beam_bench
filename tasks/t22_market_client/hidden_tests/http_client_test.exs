defmodule Ledger.Hidden.HTTPClientTest do
  use ExUnit.Case, async: true

  test "decodes a stubbed quote payload" do
    Req.Test.stub(Ledger.Market.HTTPClient, fn conn ->
      Req.Test.json(conn, %{quotes: [%{"symbol" => "AAPL", "price" => "188.00"}]})
    end)

    assert {:ok, [%{symbol: "AAPL", price: "188.00"}]} =
             Ledger.Market.HTTPClient.quotes(["AAPL"])
  end
end
