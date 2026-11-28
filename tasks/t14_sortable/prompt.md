Add a `Sortable` hook in `assets/js/app.js` and set `phx-hook="Sortable"`
        on `#positions`. Each row needs `data-id`. The hook can push
        `reorder` with `%{"ids" => ids}`. Handle that event by calling
        `Ledger.Watchlist.reorder/2`, which stores positions starting at 1.
