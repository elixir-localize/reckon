defmodule Reckon.Sky.Home do
  @moduledoc false

  # The country a reader is in, which says which city of several is meant: `Birmingham` is
  # in England to a reader in London, and in Alabama to one in Chicago.
  #
  # The reader's time zone knows it, and so does a region that the locale states, as
  # `en-GB` does. `es` states none. CLDR makes Spain of it, which is `:implied`: a guess
  # is reason enough to ask which city is meant, and not enough to take one.

  alias Localize.DateTime.Timezone
  alias Reckon.Locales

  # The country of `Etc/UTC` and the like.
  @world :"001"

  @type t :: {:known, atom()} | {:implied, atom()} | nil

  @doc false
  # From the options a line is read with, which have a `:locale` and may have a `:zone`.
  # `:home` is one that has been worked out already.
  @spec of(Keyword.t()) :: t()
  def of(options) do
    Keyword.get_lazy(options, :home, fn ->
      in_zone(Keyword.get(options, :zone)) || in_locale(Keyword.fetch!(options, :locale))
    end)
  end

  defp in_zone(zone) do
    case Map.get(Timezone.territories_by_timezone(), zone, @world) do
      @world -> nil
      country -> {:known, country}
    end
  end

  defp in_locale(%Localize.LanguageTag{locale: %{rg: country}}) when not is_nil(country) do
    {:known, country}
  end

  defp in_locale(%Localize.LanguageTag{territory: nil}) do
    nil
  end

  defp in_locale(%Localize.LanguageTag{territory: country} = tag) do
    if states?(tag, country) do
      {:known, country}
    else
      {:implied, country}
    end
  end

  # What is before the first extension has the region where there is one.
  defp states?(tag, country) do
    tag
    |> Locales.stated_subtags()
    |> Enum.member?(to_string(country))
  end
end
