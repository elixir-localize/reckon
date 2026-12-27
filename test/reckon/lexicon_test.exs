defmodule Reckon.LexiconTest do
  use ExUnit.Case, async: true

  import Reckon.Tags

  alias Reckon.Lexicon

  doctest Reckon.Lexicon

  describe "a regional tag reads its language's vocabulary" do
    # CLDR holds spelled numbers against the language alone, so `en-GB` and
    # `en-AU` have none of their own. The tables are kept by language, which is
    # what gives those two English's.
    test "a spelled ordinal is read under a regional tag" do
      assert Lexicon.ordinal("first", tag(:"en-GB")) == {:ok, 1}
      assert Lexicon.ordinal("second", tag(:"en-GB")) == {:ok, 2}
      assert Lexicon.ordinal("fourth", tag(:"en-AU")) == {:ok, 4}
      assert Lexicon.ordinal("last", tag(:"en-GB")) == {:ok, -1}
    end

    test "and so is a spelled interval" do
      assert Lexicon.interval("second", tag(:"en-GB")) == {:ok, 2}
      assert Lexicon.interval("third", tag(:"en-AU")) == {:ok, 3}
      assert Lexicon.interval("two", tag(:"en-GB")) == {:ok, 2}
      assert Lexicon.interval("other", tag(:"en-GB")) == {:ok, 2}
    end

    # The regional tables hold English's vocabulary entire, not a subset of
    # it, which is the whole claim the fix makes.
    test "the regional tables match their language's in every key" do
      english = Lexicon.recurrence(tag(:en))

      for locale <- [:"en-GB", :"en-AU"] do
        assert Lexicon.recurrence(tag(locale)) == english
        assert Lexicon.deictics(tag(locale)) == Lexicon.deictics(tag(:en))
      end
    end
  end

  describe "a language the lexicon has no words for" do
    # As every other table of the lexicon does. It used to be built from CLDR
    # on every call, with English's written words and the language's own.
    test "reads as English" do
      for name <- ["it", "pt-BR"] do
        {:ok, locale} = Localize.validate_locale(name)

        assert Lexicon.recurrence(locale) == Lexicon.recurrence(tag(:en))
        assert Lexicon.deictics(locale) == Lexicon.deictics(tag(:en))
      end
    end
  end

  describe "a locale with vocabulary of its own keeps it" do
    # The fallback must not reach a locale that has its own rule sets, and
    # German is the one that would show it: five case forms of each ordinal.
    test "an inflected locale is untouched" do
      assert Lexicon.ordinal("zweite", tag(:de)) == {:ok, 2}
      assert Lexicon.ordinal("zweiten", tag(:de)) == {:ok, 2}
      assert Lexicon.ordinal("segundo", tag(:es)) == {:ok, 2}
      assert Lexicon.ordinal("deuxième", tag(:fr)) == {:ok, 2}
      # German carries five case forms of each ordinal where English carries
      # one, so it holds several times as many. A relation rather than a
      # count: the exact number moves whenever the spelled range does, and it
      # was 28 against `@spelled_ordinals 1..5`.
      german = map_size(Lexicon.recurrence(tag(:de)).ordinals)
      english = map_size(Lexicon.recurrence(tag(:en)).ordinals)

      assert german > english * 3
    end
  end

  describe "the numbers a locale can spell" do
    # Every day a month has, so a spelled day reaches the same days a written
    # one does. It stopped at five, which left `twenty-first of June` reading
    # as June with the day dropped.
    test "run to thirty-one, not to five" do
      assert Lexicon.ordinal("twenty-first", tag(:en)) == {:ok, 21}
      assert Lexicon.ordinal("thirty-first", tag(:en)) == {:ok, 31}
      assert Lexicon.ordinal("twelfth", tag(:en)) == {:ok, 12}
    end

    # CLDR spells a German compound with soft hyphens in it — 21 is
    # `ein\u00ADund\u00ADzwanzigster` — so a key built by downcasing alone is one
    # no reader can type. Nothing below six carries them, which is why this
    # was invisible while the range stopped at five.
    test "and carry no character a reader cannot type" do
      assert Lexicon.ordinal("einundzwanzigster", tag(:de)) == {:ok, 21}
      assert Lexicon.ordinal("einundzwanzigste", tag(:de)) == {:ok, 21}

      for locale <- Lexicon.known_locales() do
        keys = Map.keys(Lexicon.recurrence(tag(locale)).ordinals)

        assert Enum.filter(keys, &Regex.match?(~r/\p{Cf}/u, &1)) == []
      end
    end
  end

  describe "the periods a locale names relative to today" do
    # Nine entries per locale, the first form of each CLDR's own: `this`, `last` and
    # `next` for a month, a year and a quarter. A locale missing one would
    # leave that phrase unread rather than failing, which is why the table is
    # asserted rather than a sample of it.
    test "are complete in every language of the lexicon" do
      expected =
        for period <- [:month, :year, :quarter], offset <- [-1, 0, 1], do: {period, offset}

      for locale <- Lexicon.known_locales() do
        table = Lexicon.deictics(tag(locale))

        for key <- expected do
          assert [_form | _more] = Map.fetch!(table, key)
        end
      end
    end

    # A day keeps its own names, because a locale names it rather than
    # describing it: `yesterday` is not `last day`, and German has
    # `vorgestern` where no locale has a word for the month before last.
    test "while a day keeps the names it has" do
      assert Lexicon.deictic("yesterday", tag(:en)) == {:ok, :yesterday}
      assert Lexicon.deictic("vorgestern", tag(:de)) == {:ok, :day_before_yesterday}
      assert Lexicon.deictic("last month", tag(:en)) == {:ok, {:month, -1}}
      assert Lexicon.deictic("ce mois-ci", tag(:fr)) == {:ok, {:month, 0}}
      assert Lexicon.deictic("今四半期", tag(:ja)) == {:ok, {:quarter, 0}}
    end

    # The tokenizer rejoins runs of up to five words into a phrase, which is
    # the longest there is: Spanish `la semana que viene`. A locale spelling
    # one in five would be silently unread, so the bound is held here rather
    # than discovered on a sheet.
    test "are never more than five words long" do
      longest =
        for locale <- Lexicon.known_locales(),
            {_key, forms} <- Lexicon.deictics(tag(locale)),
            form <- forms do
          length(String.split(form, " "))
        end

      assert Enum.max(longest) == 5
    end

    # As with the spelled ordinals: a key carrying a character no reader can
    # type is a key that can never match.
    test "and carry no character a reader cannot type" do
      unwritable =
        for locale <- Lexicon.known_locales(),
            {_key, forms} <- Lexicon.deictics(tag(locale)),
            form <- forms,
            Regex.match?(~r/\p{Cf}/u, form) do
          {locale, form}
        end

      assert unwritable == []
    end
  end

  describe "the bare currency nouns" do
    @languages [:en, :de, :fr, :es, :ja]

    test "are each a word of CLDR's own name for that currency" do
      # The list is written by hand, so this is what says a noun is spelled as
      # CLDR spells it and filed under the right code.
      for language <- @languages,
          {code, [noun | _forms]} <- Lexicon.currency_nouns(tag(language)) do
        names =
          code
          |> Almanac.Currencies.names(language)
          |> Enum.map(&Almanac.Name.normalize/1)

        assert Enum.any?(names, &String.contains?(&1, noun)),
               "#{noun} is not #{code} in #{language}"
      end
    end

    test "name one currency each, in every form" do
      for language <- @languages do
        nouns = Lexicon.currency_nouns(tag(language))

        forms =
          nouns
          |> Map.values()
          |> List.flatten()

        assert forms == Enum.uniq(forms)

        for {code, forms} <- nouns, form <- forms do
          assert Lexicon.currency_noun(form, tag(language)) == {:ok, code}
        end
      end
    end
  end
end
