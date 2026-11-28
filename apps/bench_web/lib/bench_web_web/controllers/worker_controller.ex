defmodule BenchWeb.WorkerController do
  use BenchWeb, :controller

  alias BenchCore.HardwareProfile
  alias BenchCore.Repo
  alias BenchCore.Runs

  def register(conn, params) do
    name = params["name"] || "worker"
    hardware = params["hardware"] || %{}

    profile_id =
      case hardware do
        map when map == %{} ->
          nil

        map ->
          attrs = for {key, value} <- map, into: %{}, do: {String.to_existing_atom(key), value}
          attrs = Map.put_new(attrs, :label, name)

          {:ok, profile} =
            %HardwareProfile{}
            |> HardwareProfile.changeset(attrs)
            |> Repo.insert()

          profile.id
      end

    {:ok, worker} =
      Runs.register_worker(%{
        name: name,
        status: "idle",
        hardware_profile_id: profile_id,
        last_seen_at: DateTime.utc_now() |> DateTime.truncate(:second)
      })

    json(conn, %{id: worker.id, name: worker.name})
  end

  def heartbeat(conn, %{"name" => name}) do
    json(conn, %{ok: true, name: name})
  end

  def heartbeat(conn, _params), do: json(conn, %{ok: true})
end
