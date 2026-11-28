The watchlist blocks `mount` on `Ledger.Market.quotes/1`. Move that call
        to `assign_async(:prices, ...)`. The first render shows "Loading quotes…".
        A successful result shows prices. If the client returns `{:error, _}`,
        render "Quotes unavailable" from the async failed slot.
