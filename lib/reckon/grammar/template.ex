defmodule Reckon.Grammar.Template do
  @moduledoc """
  The templates that `Reckon.Grammar` writes its phrases in.

  """

  @type part ::
          String.t()
          | {:slot, String.t(), String.t() | nil}
          | {:either, [[part()]]}

  @doc """
  Every phrase a template makes.

  ### Arguments

  * `template` is a template, as `Reckon.Grammar` describes one.

  * `fill` is a function that takes the name of a slot and its form, and returns
    the ways it can be written.

  ### Returns

  * A list of phrases.

  ### Examples

      iex> Reckon.Grammar.Template.expand("[in] {day}", fn "day", nil -> ["May 1", "1 May"] end)
      ["in May 1", "in 1 May", "May 1", "1 May"]

  """
  @spec expand(String.t(), (String.t(), String.t() | nil -> [String.t()])) :: [String.t()]
  def expand(template, fill) do
    template
    |> parse()
    |> written(fill)
    |> Enum.map(&tidy/1)
  end

  defp tidy(phrase) do
    phrase
    |> String.replace(~r/ {2,}/, " ")
    |> String.trim()
  end

  defp written([], _fill) do
    [""]
  end

  defp written([part | rest], fill) do
    for first <- ways(part, fill), other <- written(rest, fill) do
      first <> other
    end
  end

  defp ways(text, _fill) when is_binary(text) do
    [text]
  end

  defp ways({:slot, name, form}, fill) do
    fill.(name, form)
  end

  defp ways({:either, choices}, fill) do
    Enum.flat_map(choices, &written(&1, fill))
  end

  @doc """
  The parts of a template.

  ### Arguments

  * `template` is a template.

  ### Returns

  * A list of `t:part/0`.

  ### Examples

      iex> Reckon.Grammar.Template.parse("[the] {unit.one}")
      [{:either, [["the"], []]}, " ", {:slot, "unit", "one"}]

  """
  @spec parse(String.t()) :: [part()]
  def parse(template) do
    {[parts], ""} = choices(template, [], [])
    parts
  end

  # `parts` is what the choice in hand has so far and `done` the ones before it,
  # both the last first.
  defp choices("", parts, done) do
    {finished(parts, done), ""}
  end

  defp choices("|" <> rest, parts, done) do
    choices(rest, [], [Enum.reverse(parts) | done])
  end

  defp choices(<<close, rest::binary>>, parts, done) when close in [?], ?)] do
    {finished(parts, done), rest}
  end

  defp choices("[" <> rest, parts, done) do
    {inner, rest} = choices(rest, [], [])
    choices(rest, [{:either, inner ++ [[]]} | parts], done)
  end

  defp choices("(" <> rest, parts, done) do
    {inner, rest} = choices(rest, [], [])
    choices(rest, [{:either, inner} | parts], done)
  end

  defp choices("{" <> rest, parts, done) do
    [slot, rest] = String.split(rest, "}", parts: 2)
    choices(rest, [slot(String.split(slot, ".")) | parts], done)
  end

  # What a phrase needs of its own is written with a backslash before it.
  defp choices(<<"\\", character::utf8, rest::binary>>, parts, done) do
    choices(rest, text(<<character::utf8>>, parts), done)
  end

  defp choices(<<character::utf8, rest::binary>>, parts, done) do
    choices(rest, text(<<character::utf8>>, parts), done)
  end

  defp finished(parts, done) do
    Enum.reverse([Enum.reverse(parts) | done])
  end

  defp text(character, [text | parts]) when is_binary(text) do
    [text <> character | parts]
  end

  defp text(character, parts) do
    [character | parts]
  end

  defp slot([name]) do
    {:slot, name, nil}
  end

  defp slot([name, form]) do
    {:slot, name, form}
  end
end
