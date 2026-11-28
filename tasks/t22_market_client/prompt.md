Add `Ledger.Market.HTTPClient` implementing `Ledger.Market`. It GETs
        `/quotes?symbols=AAPL,MSFT` with Req and maps `%{"quotes" => [...]}` into
        `%{symbol, price}` maps. Plug the request with `{Req.Test, __MODULE__}`
        so tests can `Req.Test.stub/2` it. Do not call the network from tests.
