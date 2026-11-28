Room history should page 20 messages at a time, oldest first.
        `#messages` uses `phx-viewport-bottom="load-more"`. The event appends
        the next page. `Rooms.Chat.list_messages/2` accepts `limit` and `offset`.
