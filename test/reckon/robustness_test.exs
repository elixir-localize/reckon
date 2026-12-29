defmodule Reckon.RobustnessTest do
  use ExUnit.Case, async: true

  # Every phrase of a language is read, which takes a while where cores are few.
  @moduletag timeout: 600_000

  # Lines made of the grammar's own words in an order it does not have. None has
  # an answer to compare with: each has to come back, with an answer or with a
  # refusal that has words of its own.

  import Reckon.Answers, only: [assert_answers: 1]

  alias Reckon.{Grammar, Highlight, Refusal, Sheet}

  @now ~U[2026-12-27 12:00:00Z]
  @lines 1500
  @longest 30_000

  for locale <- Grammar.languages() do
    test "a line of #{locale} words in any order comes back" do
      :rand.seed(:exsss, {20, 26, 12})
      phrases = phrases(unquote(locale))

      lines = for _line <- 1..@lines, do: shuffled(phrases, unquote(locale))

      lost =
        lines
        |> Task.async_stream(&{&1, read(&1, unquote(locale))}, timeout: :infinity)
        |> Enum.reject(&match?({:ok, {_line, :came_back}}, &1))

      assert lost == []
    end
  end

  # Each raised, or ran to the year that is in it (2026-12-29).
  test "a line that has a period of no days, a part of no words or a year past the last" do
    assert read("chaque vendredi sauf en semaine après demain", :fr) == :came_back
    assert read("quanti giorni lavorativi fino a fine mese questo weekend", :it) == :came_back
    assert read("平日のの週末", :ja) == :came_back

    assert read("cada lunes a 60.000 las 9:00 en Berlín y a las 17:00 en Tokio", :es) ==
             :came_back

    assert Reckon.parse("every Monday 60000", locale: :en) == {:error, :too_many_days}
  end

  test "a number that is no year ends the search for one" do
    assert read("in the first quarter in 3 days", :en) == :came_back
    assert read("the first half of 5", :en) == :came_back
  end

  test "a count of a thousand or more is written in its message" do
    assert_answers([
      {:en, "every day until 2032",
       "1,831 dates · \u2068Dec 27, 2026, Dec 28, 2026, Dec 29, 2026, Dec 30, 2026\u2069 …"},
      {:ja, "2032年まで毎日", "2,197件 · \u20682026/12/27, 2026/12/28, 2026/12/29, 2026/12/30\u2069 …"}
    ])
  end

  test "an hour and then a month after a quarter" do
    assert_answers([{:en, "Q2 2027 + 3 hours + 1 month", "May 1, 2027, 3:00 AM"}])
  end

  test "phrases that end before what they need" do
    assert read("last Monday before June Friday 2027", :en) == :came_back
    assert read("how many days are left week", :en) == :came_back
    assert read("demie %", :fr) == :came_back
    assert read("semaine ouvrable", :fr) == :came_back
    assert read("先週末毎月最初の週末", :ja) == :came_back
  end

  defp read(line, locale) do
    task = Task.async(fn -> written(line, locale) end)

    case Task.yield(task, @longest) || Task.shutdown(task, :brutal_kill) do
      {:ok, _written} -> :came_back
      _no_answer -> :too_long
    end
  end

  defp written(line, locale) do
    %Sheet{lines: lines} = Sheet.new(line, locale: locale, reference_datetime: @now)

    for %{error: error} when not is_nil(error) <- lines do
      refute to_string(Refusal.message(error, locale: locale)) =~ "{$"
    end

    for %{formatted: answer} when is_binary(answer) <- lines do
      refute answer =~ "{$"
    end

    Highlight.line(line, locale: locale)
  end

  defp phrases(locale) do
    for rule <- Grammar.rules(),
        slots <- Enum.take(Grammar.cells(rule), 1),
        phrases = Grammar.phrases(rule, slots, locale),
        is_list(phrases),
        phrase <- Enum.take(phrases, 1) do
      words(phrase, locale)
    end
  end

  defp words(phrase, :ja) do
    ~r/\p{Han}+|\p{Hiragana}+|\p{Katakana}+|[\d.,:]+|./u
    |> Regex.scan(phrase)
    |> List.flatten()
  end

  defp words(phrase, _locale) do
    String.split(phrase, " ")
  end

  # The beginning of one and the end of another, with a word of a third between.
  defp shuffled(phrases, locale) do
    first = Enum.random(phrases)
    second = Enum.random(phrases)

    word =
      phrases
      |> Enum.random()
      |> Enum.random()

    first
    |> Enum.take(:rand.uniform(length(first)))
    |> Enum.concat([word | Enum.drop(second, :rand.uniform(length(second)) - 1)])
    |> Enum.join(joint(locale))
  end

  defp joint(:ja) do
    ""
  end

  defp joint(_locale) do
    " "
  end
end
