`Rooms.Chat.send_message/3` broadcasts from a `Task.start/1`, so a
        subscriber that is already joined can miss the message if it only
        checks the mailbox immediately. Broadcast on `Rooms.Chat.topic/1`
        with `{:new_message, message}` before the function returns.
