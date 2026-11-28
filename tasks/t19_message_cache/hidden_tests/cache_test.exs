defmodule Rooms.Hidden.CacheTest do
  use ExUnit.Case, async: true

  test "fresh, stale, and invalidate" do
    {:ok, pid} = Rooms.Chat.MessageCache.start_link(name: :hidden_cache, ttl_ms: 40)
    assert :miss = Rooms.Chat.MessageCache.lookup(pid, 1)
    assert :ok = Rooms.Chat.MessageCache.put(pid, 1, [%{id: 1}])
    assert {:ok, [%{id: 1}], :fresh} = Rooms.Chat.MessageCache.lookup(pid, 1)
    Process.sleep(50)
    assert {:ok, [%{id: 1}], :stale} = Rooms.Chat.MessageCache.lookup(pid, 1)
    assert :ok = Rooms.Chat.MessageCache.invalidate(pid, 1)
    assert :miss = Rooms.Chat.MessageCache.lookup(pid, 1)
  end
end
