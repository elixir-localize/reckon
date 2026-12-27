defmodule Reckon.Tokenizer.AroundAmounts do
  @moduledoc false

  # Sums whose words stand after an amount or around it: `$50 split 4 ways`,
  # `50 € mit 20 % Rabatt`, `100 increased by 20%`, `half off $60`, `$50 per
  # person for 4 people`, `5000円の半額`.
  #
  # The words that say what is done become its operator, and what is left of them
  # is a remark. Everything stays in the order it is written, since a highlighter
  # reads the tokens too.

  alias Reckon.{Locales, Token}

  # Between two values: the words there, what they do, what the second value is,
  # and the words that have to follow it, or `:last` where nothing does.
  @between %{
    en: [
      {["among", "between"], :divide, :number, ["people", "friends", "of us", "persons"]},
      {["among", "between"], :divide, :number, :last},
      {[""], :divide, :number, ["ways", "equal parts"]},
      {["for"], :divide, :number, ["people per person", "people per head", "people a head"]},
      {["with", "with a", "at", "at a", "less a", ""], :minus, :percentage,
       ["off", "discount", "reduction"]},
      {["with", "with a", "plus a", "and a", "and", ""], :plus, :percentage,
       ["tip", "surcharge", "markup", "service charge", "service"]},
      {["increased by", "raised by", "marked up by", "plus a tip of", "plus tip of", "up"], :plus,
       :percentage, []},
      {[
         "decreased by",
         "reduced by",
         "lowered by",
         "marked down by",
         "discounted by",
         "with a discount of",
         "down"
       ], :minus, :percentage, []},
      {[
         "each for",
         "apiece for",
         "per person for",
         "a person for",
         "per head for",
         "a head for",
         "pp for",
         "each times",
         "each x"
       ], :times, :number, []}
    ],
    de: [
      {["auf", "unter"], :divide, :number,
       [
         "personen",
         "leute",
         "leuten",
         "freunde",
         "aufteilen",
         "verteilen",
         "aufgeteilt",
         "verteilt"
       ]},
      {["für"], :divide, :number,
       ["personen pro person", "leute pro person", "personen pro kopf"]},
      {["mit", "abzüglich", "bei", ""], :minus, :percentage,
       ["rabatt", "nachlass", "ermäßigung", "skonto"]},
      {["mit", "zuzüglich", "und", ""], :plus, :percentage,
       ["trinkgeld", "aufschlag", "zuschlag"]},
      {["zzgl.", "zzgl", "zuzüglich"], :plus, :percentage, ["mwst", "mwst.", "umsatzsteuer"]},
      {["erhöht um", "gestiegen um", "steigt um"], :plus, :percentage, []},
      {["reduziert um", "verringert um", "gesenkt um", "gefallen um", "sinkt um"], :minus,
       :percentage, []},
      {["um"], :plus, :percentage, ["erhöht", "erhöhen", "mehr", "teurer"]},
      {["um"], :minus, :percentage,
       ["reduziert", "reduzieren", "gesenkt", "verringert", "gekürzt", "billiger", "günstiger"]},
      {["pro person für", "je person für", "pro kopf für", "jeweils für", "je für"], :times,
       :number, []}
    ],
    fr: [
      {["entre"], :divide, :number, :last},
      {["entre", "à"], :divide, :number, ["personnes", "gens", "amis"]},
      {["pour"], :divide, :number, ["personnes par personne", "personnes par tête"]},
      {["avec", "avec une", ""], :minus, :percentage,
       ["de réduction", "de remise", "de rabais", "de moins"]},
      {["avec", "et", ""], :plus, :percentage,
       ["de pourboire", "de supplément", "de majoration", "de plus"]},
      {["ht plus", "ht +", "plus"], :plus, :percentage, ["de tva"]},
      {["augmenté de", "augmentés de", "majoré de", "en hausse de"], :plus, :percentage, []},
      {["réduit de", "réduits de", "diminué de", "diminués de", "en baisse de", "remisé de"],
       :minus, :percentage, []},
      {["par personne pour", "chacun pour", "chacune pour", "par tête pour", "pièce pour"],
       :times, :number, []}
    ],
    es: [
      {["para"], :divide, :number, ["personas por persona", "personas por cabeza"]},
      {["con", "con un", "con una", ""], :minus, :percentage,
       ["de descuento", "de rebaja", "de reducción", "menos"]},
      {["con", "con un", "con una", "y", "más un", "más una", ""], :plus, :percentage,
       ["de propina", "de recargo", "de aumento", "más"]},
      {[
         "aumentado un",
         "aumentado en un",
         "aumentados un",
         "incrementado un",
         "incrementado en un"
       ], :plus, :percentage, []},
      {[
         "reducido un",
         "reducido en un",
         "reducidos un",
         "rebajado un",
         "rebajados un",
         "disminuido un"
       ], :minus, :percentage, []},
      {["por persona para", "cada uno para", "cada una para", "por cabeza para"], :times, :number,
       []}
    ],
    ja: [
      {["を"], :divide, :number, ["人で割り勘", "人で分ける", "人で分けると", "人で割ると", "人で山分け", "等分", "等分する"]},
      {["から", "より"], :minus, :percentage, ["割引", "引き", "オフ", "off", "値引き"]},
      {["から", "に"], :plus, :percentage, ["増し", "増", "上乗せ"]}
    ]
  }

  # What the whole of a sum before it is shared by: `$50 plus 20% tip split 4
  # ways`. The words after the number are a remark, or are in `@between`.
  @shared %{
    en: [
      "split",
      "split in",
      "split into",
      "cut in",
      "cut into",
      "divided in",
      "divided into",
      "split between",
      "split among",
      "split by",
      "split equally between",
      "split equally among",
      "split evenly between",
      "split evenly among",
      "shared",
      "shared by",
      "shared between",
      "shared among",
      "shared equally between",
      "shared equally among",
      "divided",
      "divided between",
      "divided among",
      "divided equally between",
      "divided equally among"
    ],
    de: ["aufgeteilt auf", "verteilt auf", "geteilt auf", "aufgeteilt unter", "geteilt unter"],
    fr: [
      "partagé entre",
      "partagés entre",
      "réparti entre",
      "répartis entre",
      "partagée entre",
      "partagées entre",
      "divisé entre",
      "divisés entre",
      "partagé en",
      "partagés en",
      "divisé en",
      "divisés en",
      "coupé en",
      "coupés en"
    ],
    es: [
      "repartido entre",
      "repartidos entre",
      "repartidas entre",
      "compartido entre",
      "compartidos entre",
      "divididos entre",
      "divididos en",
      "dividido en",
      "dividida en",
      "divididas en",
      "repartido en",
      "repartidos en",
      "repartidas en"
    ],
    ja: []
  }

  # `a tip of 20% on $50`
  @linking ~w(of von de d'un del)

  # Before an amount, and how much of it is left.
  @before %{
    en: %{
      "half off" => {1, 2},
      "half price" => {1, 2},
      "half price on" => {1, 2},
      "half the price of" => {1, 2},
      "a third off" => {2, 3},
      "one third off" => {2, 3},
      "a quarter off" => {3, 4},
      "one quarter off" => {3, 4},
      "time and a half on" => {3, 2},
      "time and a half at" => {3, 2},
      "time and a half of" => {3, 2},
      "double time on" => {2, 1},
      "double time at" => {2, 1}
    },
    de: %{"halber preis" => {1, 2}, "halber preis für" => {1, 2}, "zum halben preis" => {1, 2}},
    fr: %{"moitié prix" => {1, 2}, "demi-tarif" => {1, 2}, "à moitié prix" => {1, 2}},
    es: %{"mitad de precio" => {1, 2}, "a mitad de precio" => {1, 2}},
    ja: %{"半額" => {1, 2}}
  }

  # After an amount.
  @after_amount %{
    en: %{
      "half off" => {1, 2},
      "in half" => {1, 2},
      "split in half" => {1, 2},
      "cut in half" => {1, 2},
      "half price" => {1, 2},
      "at half price" => {1, 2},
      "for half price" => {1, 2},
      "a third off" => {2, 3},
      "a quarter off" => {3, 4},
      "halved" => {1, 2},
      "doubled" => {2, 1},
      "tripled" => {3, 1},
      "trebled" => {3, 1},
      "quadrupled" => {4, 1}
    },
    de: %{
      "zum halben preis" => {1, 2},
      "halber preis" => {1, 2},
      "halbieren" => {1, 2},
      "halbiert" => {1, 2},
      "verdoppeln" => {2, 1},
      "verdoppelt" => {2, 1},
      "verdreifacht" => {3, 1},
      "vervierfacht" => {4, 1}
    },
    fr: %{
      "en deux" => {1, 2},
      "doublé" => {2, 1},
      "doublés" => {2, 1},
      "doublée" => {2, 1},
      "triplé" => {3, 1},
      "triplés" => {3, 1},
      "triplée" => {3, 1},
      "quadruplé" => {4, 1},
      "quadruplés" => {4, 1},
      "à moitié prix" => {1, 2},
      "moitié prix" => {1, 2},
      "demi-tarif" => {1, 2}
    },
    es: %{
      "a mitad de precio" => {1, 2},
      "mitad de precio" => {1, 2},
      "por la mitad" => {1, 2},
      "duplicado" => {2, 1},
      "duplicados" => {2, 1},
      "doblado" => {2, 1},
      "doblados" => {2, 1},
      "triplicado" => {3, 1},
      "triplicados" => {3, 1},
      "cuadruplicado" => {4, 1},
      "cuadruplicados" => {4, 1},
      "a la mitad" => {1, 2}
    },
    ja: %{
      "の半額" => {1, 2},
      "半額" => {1, 2},
      "を半分に" => {1, 2},
      "を半分" => {1, 2},
      "の倍" => {2, 1},
      "を倍" => {2, 1},
      "を倍に" => {2, 1}
    }
  }

  # `tip 20% on $50` is the tip and not the two together.
  @portions %{
    en: ~w(
      tip gratuity tax commission royalty fee interest deposit discount reduction rebate
      surcharge markup
    ),
    de: ~w(
      trinkgeld provision gebühr steuer zinsen anzahlung rabatt nachlass skonto aufschlag
      zuschlag
    ),
    fr: ~w(
      pourboire commission frais taxe intérêts intérêt acompte remise réduction rabais
      supplément majoration
    ),
    es: ~w(
      propina comisión impuesto tasa intereses interés anticipo descuento rebaja reducción
      recargo
    ),
    ja: []
  }

  # `save 20% on $50` may ask for what is saved or for what is left to pay.
  @unclear %{en: ["save"], de: ["spare"], fr: ["économisez"], es: ["ahorra"], ja: []}

  @bare ["split", "shared", "divided"]
  @ways ["ways", "equal", "parts"]

  @amounts [:number, :money, :line_ref, :unit]
  @longest 5

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    language = Locales.language(locale)

    context = %{
      language: language,
      between: Map.fetch!(@between, language),
      before: Map.fetch!(@before, language),
      after: Map.fetch!(@after_amount, language)
    }

    tokens
    |> each_for(language)
    |> unclear(Map.fetch!(@unclear, language))
    |> shared(Map.fetch!(@shared, language), context)
    |> joined(nil, context)
  end

  # `je 240 € für 4 Personen`
  defp each_for([%Token{} = each, %Token{kind: :money} = amount, %Token{} = for | rest], :de) do
    if String.downcase(each.source) == "je" and String.downcase(for.source) == "für" and
         match?([%Token{kind: :number} | _rest], rest) do
      [word(each), amount, multiplied(for) | rest]
    else
      [each | each_for([amount, for | rest], :de)]
    end
  end

  defp each_for([token | rest], :de) do
    [token | each_for(rest, :de)]
  end

  defp each_for(tokens, _language) do
    tokens
  end

  defp shared(tokens, phrases, context) do
    index = Enum.find_index(tokens, &share_word?(&1, phrases)) || 0
    {before, rest} = Enum.split(tokens, index)

    case {values(before), shared_by(rest, phrases, context)} do
      {0, _shared} -> tokens
      {1, {:ok, operator, people}} -> before ++ [operator | people]
      {_several, {:ok, operator, people}} -> bracketed(before, context) ++ [operator | people]
      {_values, :error} -> tokens
    end
  end

  defp values(tokens) do
    Enum.count(tokens, &(&1.kind in [:number, :money, :percentage]))
  end

  defp bracketed(tokens, context) do
    [unwritten(:operator, :lparen) | joined(tokens, nil, context)] ++
      [unwritten(:operator, :rparen)]
  end

  defp share_word?(%Token{source: source}, phrases) do
    Enum.any?(phrases, &(hd(String.split(&1, " ")) == String.downcase(source)))
  end

  defp shared_by(tokens, phrases, context) do
    Enum.find_value(@longest..1//-1, :error, fn length ->
      {taken, rest} = Enum.split(tokens, length)
      said = spoken(taken, context)

      if said in phrases and people?(rest, said) do
        {:ok, operator(:divide, taken), rest}
      end
    end)
  end

  # `split 4 ways`, and not the `shared 3 rooms` of a remark.
  defp people?([%Token{kind: :number}, %Token{source: ways} | _rest], said)
       when said in @bare do
    String.downcase(ways) in @ways
  end

  defp people?([%Token{kind: :number} | _rest], said) do
    said not in @bare
  end

  defp people?(_rest, _said) do
    false
  end

  @doc false
  # Once the words for a sum have been read, since `auf` is one of them.
  @spec portions([Token.t()], Locales.tag()) :: [Token.t()]
  def portions(tokens, locale) do
    portion(tokens, Map.fetch!(@portions, Locales.language(locale)))
  end

  defp unclear([%Token{kind: :word, source: verb} = word | rest] = tokens, verbs) do
    if String.downcase(verb) in verbs and Enum.any?(rest, &(&1.kind == :percentage)) do
      [%{word | kind: :malformed} | rest]
    else
      tokens
    end
  end

  defp unclear(tokens, _verbs) do
    tokens
  end

  # `a tip of 20% on $50`
  defp portion(
         [%Token{source: name} = word, %Token{source: linking} = of, share, on | rest],
         names
       )
       when linking in @linking and share.kind == :percentage do
    if of?(on) and String.downcase(name) in names do
      [word, word(of), share, %{on | kind: :keyword, value: :of, alternatives: []} | rest]
    else
      [word, of, share, on | rest]
    end
  end

  defp portion(
         [%Token{source: name} = word, %Token{kind: :percentage} = share, on | rest] = tokens,
         names
       ) do
    if of?(on) and String.downcase(name) in names do
      [word, share, %{on | kind: :keyword, value: :of, alternatives: []} | rest]
    else
      tokens
    end
  end

  # `tip on $50 at 20%`
  defp portion([%Token{source: name} = word, on, amount, at, share], names)
       when amount.kind in [:number, :money] and share.kind == :percentage do
    if String.downcase(name) in names and on.kind in [:word, :keyword] and
         at.kind in [:word, :keyword] do
      [%{word | kind: :word}, %{on | kind: :word}, amount, multiplied(at), share]
    else
      [word, on, amount, at, share]
    end
  end

  # `50 € Trinkgeld 20 %`
  defp portion([amount, %Token{source: name} = word, share], names)
       when amount.kind in [:number, :money] and share.kind == :percentage do
    if String.downcase(name) in names do
      [amount, %{word | kind: :malformed}, share]
    else
      [amount, word, share]
    end
  end

  # `una docena de huevos`, `una veintena de huevos`
  defp portion(
         [%Token{kind: :number, value: dozens} = number, %Token{source: "de"} = of, egg | rest],
         _names
       )
       when is_integer(dozens) and (rem(dozens, 12) == 0 or rem(dozens, 10) == 0) do
    if egg.kind == :word do
      [number, word(of), egg | rest]
    else
      [number, of, egg | rest]
    end
  end

  # `1人5000円で4人` is so much for each of four.
  defp portion(
         [%Token{kind: :number, value: 1} = one, %Token{source: "人"} = person | rest],
         _names
       ) do
    case Enum.split_while(rest, &(&1.kind != :money)) do
      {each, [money, %Token{source: "で"} = by, %Token{kind: :number} = people | rest]} ->
        Enum.map([one, person | each], &word/1) ++ [money, multiplied(by), people | rest]

      _another ->
        [one, person | rest]
    end
  end

  # `a discount of 20%`, `my tip 20%`
  defp portion([%Token{kind: kind} = word, %Token{} = named | rest], names)
       when kind == :word or word.value == :per do
    if String.downcase(named.source) in names do
      [word | portion([named | rest], names)]
    else
      [word, named | rest]
    end
  end

  defp portion(tokens, _names) do
    tokens
  end

  defp of?(%Token{value: value, source: source}) do
    value in [:on, :to, :of] or String.downcase(source) in ["auf", "sur", "sobre"]
  end

  defp word(%Token{source: source} = token) do
    %{token | kind: :word, value: source, alternatives: []}
  end

  defp multiplied(at) do
    %{at | kind: :operator, value: :times, alternatives: []}
  end

  defp joined([], _before, _context) do
    []
  end

  defp joined([token | rest] = tokens, before, context) do
    case around(tokens, before, context) do
      {:ok, [_ | _] = read, rest} -> read ++ joined(rest, List.last(read), context)
      :error -> [token | joined(rest, token, context)]
    end
  end

  defp around(tokens, %Token{kind: kind}, context) when kind in @amounts do
    with :error <- part_left(tokens, context) do
      Enum.find_value(context.between, :error, &between(tokens, &1, context))
    end
  end

  defp around(tokens, _before, context) do
    case phrase(tokens, context.before, context) do
      {taken, {part, parts}, [%Token{kind: kind} | _more] = rest}
      when kind in [:number, :money] ->
        {:ok, [number(part / parts, taken), unwritten(:operator, :times)], rest}

      _another ->
        :error
    end
  end

  defp part_left(tokens, context) do
    case phrase(tokens, context.after, context) do
      {taken, {part, parts}, rest} ->
        {:ok, [operator(:times, taken), unwritten(:number, part / parts)], rest}

      nil ->
        :error
    end
  end

  defp phrase(tokens, phrases, context) do
    Enum.find_value(@longest..1//-1, fn length ->
      {taken, rest} = Enum.split(tokens, length)
      part = Map.get(phrases, spoken(taken, context))

      if length(taken) == length and not is_nil(part) do
        {taken, part, rest}
      end
    end)
  end

  defp between(tokens, {opening, operator, kind, closing}, context) do
    Enum.find_value(@longest..0//-1, fn length ->
      {taken, rest} = Enum.split(tokens, length)

      if length(taken) == length and spoken(taken, context) in opening do
        done(taken, operator, kind, closing, rest, context)
      end
    end)
  end

  defp done(taken, operator, kind, closing, [%Token{kind: kind} = value | rest], context) do
    if closed?(rest, closing, context) and not listed?(rest) do
      {:ok, [operator(operator, taken), value], remark(rest, closing, context)}
    end
  end

  defp done(_taken, _operator, _kind, _closing, _tokens, _context) do
    nil
  end

  defp closed?(_rest, [], _context) do
    true
  end

  defp closed?(rest, :last, _context) do
    Enum.empty?(rest)
  end

  defp closed?(rest, closing, context) do
    not is_nil(closing_length(rest, closing, context))
  end

  defp closing_length(_rest, :last, _context) do
    nil
  end

  defp closing_length(rest, closing, context) do
    Enum.find(@longest..1//-1, fn length ->
      taken = Enum.take(rest, length)

      length(taken) == length and spoken(taken, context) in closing
    end)
  end

  # The words that close a phrase have been read, and say nothing more: the `off`
  # of `with 20% off`, and the people of `for 4 people`, who are no unit.
  defp remark(rest, closing, context) do
    length = closing_length(rest, closing, context) || people(rest)
    {taken, rest} = Enum.split(rest, length)

    Enum.map(taken, &word/1) ++ rest
  end

  defp people([%Token{kind: :unit, value: value} | _rest]) when value in ["person", "item"] do
    1
  end

  defp people(_rest) do
    0
  end

  # `between 4 and 5`
  defp listed?([%Token{value: :intersect}, %Token{kind: :number} | _rest]) do
    true
  end

  defp listed?(_rest) do
    false
  end

  defp operator(operator, []) do
    unwritten(:operator, operator)
  end

  defp operator(operator, taken) do
    :operator
    |> Token.new(operator, source(taken))
    |> Token.covering(taken)
  end

  defp number(value, taken) do
    :number
    |> Token.new(value, source(taken))
    |> Token.covering(taken)
  end

  defp unwritten(kind, value) do
    Token.new(kind, value, "")
  end

  defp source(taken) do
    Enum.map_join(taken, " ", & &1.source)
  end

  defp spoken(tokens, %{language: :ja}) do
    Enum.map_join(tokens, &String.downcase(&1.source))
  end

  defp spoken(tokens, _context) do
    Enum.map_join(tokens, " ", &String.downcase(&1.source))
  end
end
