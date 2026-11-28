`Rooms.Chat.send_message/3` should broadcast `{:new_message, message}` on
        `Rooms.PubSub` using `Rooms.Chat.topic/1` before it returns. The room
        LiveView subscribes when connected and appends messages it does not
        already show, so a second open view sees the line without a refresh.
