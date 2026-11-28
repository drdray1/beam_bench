Add `Rooms.Chat.MessageCache`, a GenServer with an ETS table.
        `lookup/2` returns `:miss`, `{:ok, messages, :fresh}`, or
        `{:ok, messages, :stale}` once `ttl_ms` has passed. `put/3` stores
        rows. `invalidate/2` drops one room. `start_link/1` accepts `name`
        and `ttl_ms`.
