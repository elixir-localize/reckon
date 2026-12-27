defmodule Reckon.Tokenizer.DatedRatesTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  alias Reckon.Refusal

  test "a rate with an end is refused in every language" do
    assert_answers([
      {:en, "€20 per day until June 5", :refused},
      {:en, "€20/day until Friday", :refused},
      {:en, "2 hours a day until June 5", :refused},
      {:en, "€20 per day from Monday to Friday", :refused},
      {:de, "20 € pro Tag bis 5. Juni", :refused},
      {:fr, "20 € par jour jusqu'au 5 juin", :refused},
      {:es, "20 € al día hasta el día 15", :refused},
      {:ja, "1日20ユーロ 6月5日まで", :refused},
      {:ja, "6月5日まで1日20ユーロ", :refused},
      {:ja, "1日20ユーロ 月末まで", :refused}
    ])
  end

  test "a rate with no end is a rate" do
    assert_answers([
      {:en, "rent €900 per month from June", "€900.00/month"},
      {:en, "€20 per hour on Friday", "€20.00/hour"},
      {:en, "€20/hour before 7pm", "€20.00/hour"},
      {:en, "€20 per day × 5 days", "€100.00"}
    ])
  end

  test "the refusal is said in each language" do
    messages =
      for locale <- [:en, :de, :fr, :es, :ja], do: Refusal.message(:dated_rate, locale: locale)

    assert length(Enum.uniq(messages)) == 5
  end
end
