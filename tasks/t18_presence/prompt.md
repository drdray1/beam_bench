Track room members with Phoenix.Presence. Start `Rooms.Presence` under
        the application supervisor. When a LiveView connects, track the user's
        email on `Rooms.Chat.topic/1` and render the emails in `#presence`.
        Apply `presence_diff` broadcasts so a leave drops that email.
