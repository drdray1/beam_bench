Add `Ledger.Watchlist.import_csv/2`. The CSV has a header `symbol,notes`
        and one symbol per row. Insert every row in a single transaction.
        If any row is invalid, roll back and return `{:error, %{row: line_number, errors: errors}}`
        with no new rows left in the database. Line numbers count from 1 including
        the header, so the first data row is line 2.
