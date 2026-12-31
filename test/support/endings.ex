defmodule Reckon.Endings do
  @moduledoc """
  Every kind of day and repeat of the corpus with every ending, after it and before it.

  An ending is what may be said of any of them: an hour, a part of the day, how often, how
  long, from when, until when and what is left out. A line with one has to have it in its
  tree or be refused, since an answer that leaves it out is one to another question. Said
  first, it has to mean what it means last.

  Each function returns what is wrong. The lines are those of the corpus, one for each shape
  of tree, so that a new kind of day is in the matrix as soon as it is in the corpus.

  """

  alias Reckon.Tags

  @corpus Path.expand("../parallel/every_language.txt", __DIR__)
  @external_resource @corpus

  @languages [:en, :de, :fr, :es, :it, :ja]

  # Nothing is left of a repeat until December 24 on the day before, and all of a year on
  # the day after.
  @now ~U[2026-12-27 12:00:00Z]

  @last %{
    at: ["at 9am", "um 9 Uhr", "à 9h", "a las 9:00", "alle 9:00", "9時に"],
    part: ["in the evening", "abends", "le soir", "por la noche", "la sera", "の夜"],
    during: [
      "from 9am to 5pm",
      "von 9 bis 17 Uhr",
      "de 9h à 17h",
      "de 9:00 a 17:00",
      "dalle 9:00 alle 17:00",
      "の9時から17時まで"
    ],
    until: [
      "until December 24",
      "bis 24. Dezember",
      "jusqu'au 24 décembre",
      "hasta el 24 de diciembre",
      "fino al 24 dicembre",
      nil
    ],
    from: [
      "from June 5",
      "ab dem 5. Juni",
      "à partir du 5 juin",
      "a partir del 5 de junio",
      "dal 5 giugno",
      nil
    ],
    times: ["3 times", "3 Mal", "3 fois", "3 veces", "3 volte", "3回"],
    except: [
      "except June 7",
      "außer 7. Juni",
      "sauf le 7 juin",
      "excepto el 7 de junio",
      "tranne il 7 giugno",
      nil
    ],
    in: ["in June", "im Juni", "en juin", "en junio", "a giugno", nil],
    lasts: [
      "for 3 weeks",
      "3 Wochen lang",
      "pendant 3 semaines",
      "durante 3 semanas",
      "per 3 settimane",
      nil
    ]
  }

  @first %{
    at: ["at 9am", "um 9 Uhr", "à 9h", "a las 9:00", "alle 9:00", nil],
    during: [
      "from 9am to 5pm",
      "von 9 bis 17 Uhr",
      "de 9h à 17h",
      "de 9:00 a 17:00",
      "dalle 9:00 alle 17:00",
      nil
    ],
    until: [
      "until December 24,",
      "bis 24. Dezember",
      "jusqu'au 24 décembre,",
      "hasta el 24 de diciembre,",
      "fino al 24 dicembre,",
      "12月24日まで"
    ],
    from: [
      "from June 5,",
      "ab dem 5. Juni",
      "à partir du 5 juin,",
      "a partir del 5 de junio,",
      "dal 5 giugno,",
      "6月5日から"
    ],
    times: ["3 times", "3 Mal", "3 fois", "3 veces", "3 volte", nil],
    in: ["in June,", "im Juni", "en juin,", "en junio,", "a giugno,", "6月の"]
  }

  @evening [:sunset, :golden_hour, :evening_golden_hour]

  # Only one of these is said of a day.
  @hours [:at, :part, :during]

  @days ~w(date weekday nth holiday day_part relative named_day sky)a

  # What an ending is said of a single day for.
  @of_a_day [:at, :part, :during, :times, :until, :from, :except]

  @type wrong :: {ending :: atom(), line :: String.t(), tree :: term()}

  @doc """
  Returns the languages of the matrix.

  """
  @spec languages() :: [atom()]
  def languages do
    @languages
  end

  @doc """
  Returns the lines with an ending that was left out of the tree.

  ### Arguments

  * `language` is the code of a language of the corpus.

  ### Returns

  * `{read, wrong}`, how many lines have a tree and those whose tree is without the ending.

  """
  @spec last(atom()) :: {non_neg_integer(), [wrong()]}
  def last(language) do
    each(language, @last, fn {line, tree}, kind, ending ->
      with_it = join(line, ending, language)

      judged(kind, with_it, tree, parse(with_it, language))
    end)
  end

  @doc """
  Returns the lines with an ending said first that do not mean what they do with it last.

  ### Arguments

  * `language` is the code of a language of the corpus.

  ### Returns

  * `{read, wrong}`, how many lines have a tree and those whose tree is another one.

  """
  @spec first(atom()) :: {non_neg_integer(), [wrong()]}
  def first(language) do
    each(language, @first, fn {line, tree}, kind, ending ->
      before = join(ending, line, language)
      read = parse(before, language)
      after_it = parse(join(line, String.trim_trailing(ending, ","), language), language)

      # `9:006月の` is said by nobody.
      if is_nil(after_it) or is_nil(read) or {language, kind} == {:ja, :in} do
        judged(kind, before, tree, read)
      else
        same(kind, before, read, after_it)
      end
    end)
  end

  defp each(language, endings, judge) do
    index = Enum.find_index(@languages, &(&1 == language))

    judged =
      language
      |> lines()
      |> Task.async_stream(
        fn {_line, tree} = said ->
          for {kind, endings} <- endings,
              ending = Enum.at(endings, index),
              room?(kind, tree) do
            judge.(said, kind, ending)
          end
        end,
        timeout: :infinity
      )
      |> Enum.flat_map(fn {:ok, judged} -> judged end)

    {Enum.count(judged, &(&1 == :read)), Enum.filter(judged, &is_tuple/1)}
  end

  defp judged(_kind, _line, _tree, nil) do
    :refused
  end

  defp judged(kind, line, tree, read) do
    if held?(kind, tree, read) do
      :read
    else
      {kind, line, read}
    end
  end

  defp same(kind, line, read, after_it) do
    if sorted(read) == sorted(after_it) do
      :read
    else
      {kind, line, read}
    end
  end

  # A repeat keeps its days and all that was said of it, and has one thing more.
  defp held?(:in, {:repeat, _every, days, _said}, {:repeat, _another, which, bounds}) do
    (months?(which) or Keyword.has_key?(bounds, :from)) and without(which) == without(days)
  end

  defp held?(kind, {:repeat, every, days, said}, {:repeat, every, which, bounds}) do
    without(which) == without(days) and kept?(kind, which, bounds) and
      Enum.all?(said, fn {key, value} -> bounds[key] == value or moves?(key, kind, bounds) end)
  end

  defp held?(_kind, {:repeat, _every, _days, _said}, _read) do
    false
  end

  # A sunset is in the evening.
  defp held?(:part, {:sky, event, _day, _place}, _read) when event in @evening do
    true
  end

  defp held?(_kind, tree, read) do
    tree != read
  end

  # The June of `until June from June 5` is the one after, and the first two of `except the
  # first two from June 5` are counted from then.
  defp moves?(key, kind, bounds) do
    key == :for or (key == :until and kind == :from and Keyword.has_key?(bounds, :until)) or
      (key == :except and Keyword.has_key?(bounds, :except)) or
      (key == :until and kind == :times)
  end

  defp kept?(:lasts, which, bounds) do
    Keyword.has_key?(bounds, :for) or inspect(which) =~ "lasts"
  end

  defp kept?(kind, which, bounds) do
    Keyword.has_key?(bounds, kind) or inspect(which) =~ "#{kind}: "
  end

  defp months?(which) do
    [which | Keyword.get(which, :any, [])]
    |> List.flatten()
    |> Enum.any?(&match?({:months, _months}, &1))
  end

  defp without(which) do
    which
    |> Keyword.drop([:months, :lasts])
    |> Enum.map(fn
      {:any, members} -> {:any, Enum.map(members, &Keyword.drop(&1, [:months, :lasts]))}
      days -> days
    end)
    |> Enum.sort()
  end

  defp sorted({:repeat, every, which, bounds}) do
    {:repeat, every, Enum.sort(which), Enum.sort(bounds)}
  end

  defp sorted(tree) do
    tree
  end

  # Whether the line has not said it already.
  defp room?(kind, {:repeat, _every, which, bounds}) do
    not Keyword.has_key?(bounds, kind) and not Keyword.has_key?(which, kind) and
      (kind not in @hours or not Enum.any?(@hours, &Keyword.has_key?(bounds, &1)))
  end

  defp room?(kind, {:day_part, _part, _day}) do
    kind in @of_a_day and kind != :part
  end

  defp room?(kind, _day) do
    kind in @of_a_day
  end

  # One line for each shape of tree.
  defp lines(language) do
    @corpus
    |> File.read!()
    |> String.split("\n\n")
    |> Enum.flat_map(&said(&1, language))
    |> Enum.uniq()
    |> Task.async_stream(&{&1, parse(&1, language)}, timeout: :infinity)
    |> Enum.map(fn {:ok, line} -> line end)
    |> Enum.filter(fn {_line, tree} -> of_days?(tree) end)
    |> Enum.uniq_by(fn {_line, tree} -> shape(tree) end)
  end

  defp said(block, language) do
    lines =
      block
      |> String.split("\n", trim: true)
      |> Enum.reject(&String.starts_with?(&1, "#"))

    case lines do
      ["!" <> _refused | _rest] -> []
      [english | _rest] when language == :en -> [String.trim(english)]
      [_english | rest] -> Enum.flat_map(rest, &in_language(String.trim(&1), "#{language} "))
      [] -> []
    end
  end

  defp in_language(line, code) do
    if String.starts_with?(line, code) do
      line
      |> String.replace_prefix(code, "")
      |> String.split(" ; ")
      |> Enum.map(&String.trim/1)
    else
      []
    end
  end

  defp of_days?(tree) do
    is_tuple(tree) and elem(tree, 0) in [:repeat | @days]
  end

  # The tree without its numbers.
  defp shape(number) when is_number(number) do
    :number
  end

  defp shape(%Date{}) do
    :date
  end

  defp shape(tuple) when is_tuple(tuple) do
    tuple
    |> Tuple.to_list()
    |> shape()
  end

  defp shape(list) when is_list(list) do
    list
    |> Enum.map(&shape/1)
    |> Enum.dedup()
  end

  defp shape(name) when is_binary(name) do
    :name
  end

  defp shape(other) do
    other
  end

  defp join(one, another, :ja) do
    one <> another
  end

  defp join(one, another, _language) do
    one <> " " <> another
  end

  defp parse(line, language) do
    case Reckon.parse(line, locale: Tags.tag(language), reference_datetime: @now) do
      {:ok, tree} -> tree
      {:error, _reason} -> nil
    end
  end
end
