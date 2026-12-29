defmodule Reckon.Parallel do
  @moduledoc """
  The same meaning in every language, and what is made of each.

  The tree of a line has no language in it, so two ways of saying one thing are read
  alike when their trees are equal. `test/parallel` has the lines. `every_language.txt` has
  each meaning in every language that is read, and a file named for the code of a language,
  such as `it.txt`, has more ways of that one. All of them are of an English line, whose
  tree is what the others have to be.

  A new language is done when its lines in `every_language.txt` are read, and
  `mix reckon.language` lists the ones that are not.

  """

  alias Reckon.Language

  @folder "test/parallel"
  @shared "every_language.txt"

  # English where the money is the euro, so that its `cents` are those of the others.
  @english "en-IE"

  # The moon does not rise in Paris every day, and a tree has the day in it.
  @moment ~U[2026-12-27 12:00:00Z]

  @typedoc "One meaning: its English, whether it is refused, and the ways to say it."
  @type row :: %{
          english: String.t(),
          refused?: boolean(),
          said: %{atom() => [String.t()] | {:not_said, String.t()}}
        }

  @typedoc "A line that is not read as the English one, and the two trees."
  @type miss :: {String.t(), String.t(), read: term(), expected: term()}

  @doc "The meanings that every language has to have, in the order they are written."
  @spec rows() :: [row(), ...]
  def rows do
    @folder
    |> Path.join(@shared)
    |> read()
  end

  @doc "The meanings that one language has more ways of saying, and none if it has no file."
  @spec more(atom()) :: [row()]
  def more(language) do
    path = Path.join(@folder, "#{language}.txt")

    if File.exists?(path) do
      read(path)
    else
      []
    end
  end

  @doc "The meanings that a language does not say, nor says why it does not."
  @spec missing(atom()) :: [String.t()]
  def missing(language) do
    for row <- rows(), language != :en, not is_map_key(row.said, language) do
      row.english
    end
  end

  @doc "Every way of a language that is not read as the English line is."
  @spec wrong(atom()) :: [miss()]
  def wrong(language) do
    (rows() ++ more(language))
    |> Task.async_stream(&misses(&1, language), timeout: :infinity)
    |> Enum.flat_map(&elem(&1, 1))
  end

  defp misses(row, language) do
    expected = tree(row.english, @english)

    if row.refused? == refused?(expected) do
      for line <- ways(row.said[language]),
          read = tree(line, language),
          not alike?(read, expected) do
        {row.english, line, read: read, expected: expected}
      end
    else
      [{row.english, row.english, read: expected, expected: refusal(row)}]
    end
  end

  defp refusal(%{refused?: true}) do
    :refused
  end

  defp refusal(_row) do
    :read
  end

  defp ways(lines) when is_list(lines) do
    lines
  end

  defp ways(_not_said) do
    []
  end

  # A line may be refused for another reason than the English one is.
  defp alike?(read, expected) do
    read == expected or (refused?(read) and refused?(expected))
  end

  # A conversion of money that has no rate here is read.
  defp refused?({:error, {:no_exchange_rate, _from, _to}}) do
    false
  end

  defp refused?(read) do
    match?({:error, _reason}, read)
  end

  # Which hours an evening has is for the language to say.
  defp tree(line, locale) do
    line
    |> Reckon.parse(locale: locale, reference_datetime: @moment)
    |> without_hours()
  end

  defp without_hours({:day_part, {part, _from, _to}, day}) do
    {:day_part, part, without_hours(day)}
  end

  defp without_hours(tree) when is_tuple(tree) do
    tree
    |> Tuple.to_list()
    |> Enum.map(&without_hours/1)
    |> List.to_tuple()
  end

  defp without_hours([first | rest]) do
    [without_hours(first) | without_hours(rest)]
  end

  defp without_hours(part) do
    part
  end

  defp read(path) do
    path
    |> File.read!()
    |> String.split("\n")
    |> Enum.reject(&(String.trim(&1) == "" or String.starts_with?(&1, "#")))
    |> Enum.chunk_while([], &gathered/2, &{:cont, Enum.reverse(&1), []})
    |> Enum.reject(&Enum.empty?/1)
    |> Enum.map(&row/1)
  end

  # A line that begins at the margin begins a meaning.
  defp gathered("  " <> said, lines) do
    {:cont, [said | lines]}
  end

  defp gathered(english, lines) do
    {:cont, Enum.reverse(lines), [english]}
  end

  defp row(["! " <> english | said]) do
    %{english: english, refused?: true, said: Map.new(said, &said/1)}
  end

  defp row([english | said]) do
    %{english: english, refused?: false, said: Map.new(said, &said/1)}
  end

  defp said(line) do
    [code, ways] = String.split(line, " ", parts: 2)

    {Enum.find(Language.codes(), &(Atom.to_string(&1) == code)), ways(code, ways)}
  end

  defp ways(_code, "- " <> why) do
    {:not_said, why}
  end

  defp ways(_code, lines) do
    lines
    |> String.split(" ; ")
    |> Enum.map(&String.trim/1)
  end
end
