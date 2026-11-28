defmodule Pantry.ObanConfig do
  @moduledoc """
  Oban crontab for pantry. Workers register their schedule here.
  """

  @spec crontab() :: list()
  def crontab, do: []
end
