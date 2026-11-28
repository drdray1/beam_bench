defmodule Pantry.Accounts.Password do
  @moduledoc """
  Password hashing for fixture accounts.

  Uses HMAC-SHA256 with a per-user salt so the apps do not need a native
  bcrypt NIF. Session tokens, scopes, and changesets match `phx.gen.auth`.
  """

  @spec hash(String.t()) :: String.t()
  def hash(password) when is_binary(password) do
    salt = :crypto.strong_rand_bytes(16)
    digest = digest(salt, password)
    "v1:" <> Base.encode64(salt) <> ":" <> Base.encode64(digest)
  end

  @spec verify(String.t(), String.t()) :: boolean()
  def verify(password, stored) when is_binary(password) and is_binary(stored) do
    case String.split(stored, ":", parts: 3) do
      ["v1", salt_b64, digest_b64] ->
        salt = Base.decode64!(salt_b64)
        expected = Base.decode64!(digest_b64)
        Plug.Crypto.secure_compare(digest(salt, password), expected)

      _ ->
        false
    end
  end

  defp digest(salt, password), do: :crypto.mac(:hmac, :sha256, salt, password)
end
