defmodule Reckon.CLI.Reader do
  @moduledoc false

  # The locale and the time zone of whoever is at the terminal, where they are not given.

  alias Reckon.Locales

  @doc false
  # The `de_AT.UTF-8` of the environment is `de-AT`. A language that Reckon does not read
  # is read as English.
  @spec locale((String.t() -> String.t() | nil)) :: Locales.tag()
  def locale(environment \\ &System.get_env/1) do
    said =
      ["LC_ALL", "LC_MESSAGES", "LANG"]
      |> Enum.map(environment)
      |> Enum.find(&(&1 not in [nil, ""]))

    case Locales.resolve(tag(said)) do
      {:ok, locale} -> locale
      {:error, _reason} -> Locales.english()
    end
  end

  defp tag(nil) do
    "en"
  end

  defp tag(said) do
    said
    |> String.split([".", "@"])
    |> hd()
    |> String.replace("_", "-")
  end

  @doc false
  # The zone that `TZ` names, or that the clock of the machine is set to.
  @spec zone((String.t() -> String.t() | nil), Path.t()) :: String.t() | nil
  def zone(environment \\ &System.get_env/1, link \\ "/etc/localtime") do
    said = String.trim_leading(environment.("TZ") || "", ":")

    Enum.find([said, linked(link)], &zone?/1)
  end

  defp linked(link) do
    with {:ok, path} <- File.read_link(link),
         [_before, zone] <- String.split(path, "zoneinfo/", parts: 2) do
      zone
    end
  end

  @doc false
  @spec zone?(term()) :: boolean()
  def zone?(name) do
    is_binary(name) and name != "" and match?({:ok, _now}, DateTime.now(name))
  end
end
