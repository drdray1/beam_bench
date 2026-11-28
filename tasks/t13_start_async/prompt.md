`ResearchLive` streams tokens with `Task.start/1` and `handle_info`.
        Move that work to `start_async/3` and `handle_async/3`. The brief should
        still end up containing "alpha beta gamma". Do not leave a `Task.start`.
