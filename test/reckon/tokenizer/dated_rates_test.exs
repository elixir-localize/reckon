defmodule Reckon.Tokenizer.DatedRatesTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  alias Reckon.Refusal

  test "a rate is added up to its end in every language" do
    assert_answers([
      {:en, "€20 per day until June 5", "€3,200.00"},
      {:en, "€20/day until Friday", "€100.00"},
      {:en, "€100/night until Friday", "€500.00"},
      {:en, "2 hours a day until June 5", "320 hours"},
      {:en, "60 km/h until 5pm", "300 kilometers"},
      {:de, "20 € pro Tag bis 5. Juni", "3.200,00 €"},
      {:fr, "20 € par jour jusqu'au 5 juin", "3 200,00 €"},
      {:es, "20 € al día hasta el día 15", "380,00 €"},
      {:es, "20 €/hora hasta las 17:00", "100,00 €"},
      {:ja, "1日20ユーロ 6月5日まで", "€3,200.00"},
      {:ja, "1日20ユーロ、15日まで", "€380.00"},
      {:ja, "6月5日まで1日20ユーロ", "€3,200.00"}
    ])
  end

  test "a rate from one time of a day to another" do
    assert_answers([
      {:en, "€20/hour from 9am to 5pm", "€160.00"},
      {:de, "20 €/Stunde von 9 bis 17 Uhr", "160,00 €"},
      {:es, "20 €/hora de las 9:00 a las 17:00", "160,00 €"},
      {:ja, "時給20ユーロで9時から17時まで", "€160.00"}
    ])
  end

  test "is refused where it is not clear what is paid for" do
    assert_answers([
      {:en, "€20 per day from Monday to Friday", :refused},
      {:en, "€20 per day from June 1 to June 5", :refused},
      {:en, "€20 per day through June 5", :refused},
      {:en, "€900 per month until June 5", :refused},
      {:en, "€50 per week until June 5", :refused},
      {:en, "€20 per day until June 5 for 3 people", :refused},
      {:en, "€20 per day until Friday + €5", :refused},
      {:en, "€20 per day until June 5, 2020", :refused},
      {:fr, "20 €/heure à 19:00", :refused},
      {:ja, "1日20ユーロ 月末まで", :refused},
      {:ja, "17時までの時給20ユーロ", :refused}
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
      for locale <- [:en, :de, :fr, :es, :it, :ja],
          do: Refusal.message(:dated_rate, locale: locale)

    assert length(Enum.uniq(messages)) == 6
  end

  test "the hours of a day are paid for, whichever is said first" do
    assert_answers([
      {:en, "Monday 9am to 5pm at $20/hour", "$160.00"},
      {:en, "$20/hour the 13th 9am to 5pm", "$160.00"},
      {:en, "Monday 9am to Tuesday 5pm at $20/hour", "$640.00"},
      {:en, "Monday 9am to 5:30pm at $20/hour", "$170.00"},
      {:en, "Monday noon to midnight at $20/hour", "$240.00"},
      {:es, "lunes del mediodía a medianoche a 20 €/hora", "240,00 €"},
      {:ja, "月曜日の9時から17時まで時給20ユーロ", "€160.00"}
    ])
  end

  test "days alone are refused, since they may be nights or days of work" do
    assert_answers([
      {:en, "June 1 to June 5 at €100/day", :refused},
      {:en, "June 1 to June 5 at $20/hour", :refused}
    ])
  end
end
